import 'dart:async';

import 'package:bizconnect_mobile/core/bloc/paged_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/presentation/bloc/community_blocs.dart';

import 'participation_fake.dart';

void main() {
  late FakeCommunity repository;
  setUp(() {
    repository = FakeCommunity();
  });
  Future<SurveyFormBloc> survey() async {
    final bloc = SurveyFormBloc(repository, 'tenant-a', 'survey-a');
    addTearDown(bloc.close);
    bloc.add(const SurveyFormLoadRequested());
    await pumpEventQueue();
    return bloc;
  }

  Future<BallotBloc> ballot() async {
    final bloc = BallotBloc(repository, 'tenant-a', 'vote-a', clock: () => repository.now);
    addTearDown(bloc.close);
    bloc.add(const BallotLoadRequested());
    await pumpEventQueue();
    return bloc;
  }

  test('MOB-SURVEY-001 [A] unanswered required question is blocked without sending', () async {
    final bloc = await survey();
    bloc.add(const SurveyFormSubmitted());
    await pumpEventQueue();
    expect(bloc.state.errors, contains('question-a'));
    expect(repository.surveyCalls, 0);
  });
  test('MOB-SURVEY-002 [B] rating upper bound five is accepted only once', () async {
    final bloc = await survey();
    bloc.add(const SurveyFormSetNumberRequested('question-a', '5'));
    bloc.add(const SurveyFormSubmitted());
    await pumpEventQueue();
    bloc.add(const SurveyFormSubmitted());
    await pumpEventQueue();
    expect(repository.sent.single.numberValue, 5);
    expect(repository.surveyCalls, 1);
    expect(bloc.state.submitted, isTrue);
  });
  test('MOB-SURVEY-003 [B] rating six is rejected and draft preserved', () async {
    final bloc = await survey();
    bloc.add(const SurveyFormSetNumberRequested('question-a', '6'));
    bloc.add(const SurveyFormSubmitted());
    await pumpEventQueue();
    expect(bloc.state.errors, contains('question-a'));
    expect(bloc.state.answers['question-a']!.number, '6');
    expect(repository.surveyCalls, 0);
  });
  test('MOB-SURVEY-004 [A] network failure retains answer so user can retry', () async {
    repository.failure = const AppFailure(FailureCategory.network);
    final bloc = await survey();
    bloc.add(const SurveyFormSetNumberRequested('question-a', '3'));
    bloc.add(const SurveyFormSubmitted());
    await pumpEventQueue();
    expect(bloc.state.submitted, isFalse);
    expect(bloc.state.answers['question-a']!.number, '3');
    repository.failure = null;
    bloc.add(const SurveyFormSubmitted());
    await pumpEventQueue();
    expect(bloc.state.submitted, isTrue);
  });
  test('MOB-SURVEY-005 [N] numeric question accepts comma decimal and sends a number', () async {
    repository.surveyData = const SurveyParticipation(
      surveyId: 'survey-a',
      title: 'Khảo sát',
      anonymousResponse: false,
      questions: [
        SurveyQuestion(
          questionId: 'question-a',
          questionText: 'Số lượng',
          type: SurveyQuestionType.number,
          isRequired: true,
        ),
      ],
    );
    final bloc = await survey();
    bloc.add(const SurveyFormSetNumberRequested('question-a', '12,50'));
    bloc.add(const SurveyFormSubmitted());
    await pumpEventQueue();
    expect(repository.sent.single.numberValue, 12.5);
  });
  test('MOB-VOTE-001 [A] no selected option means no vote request', () async {
    final bloc = await ballot();
    bloc.add(BallotCastRequested());
    await pumpEventQueue();
    expect(repository.voteCalls, 0);
  });
  test('MOB-VOTE-002 [N] successfully voted company cannot cast a second vote', () async {
    final bloc = await ballot();
    bloc.add(const BallotChooseRequested('option-a'));
    bloc.add(BallotCastRequested());
    await pumpEventQueue();
    bloc.add(BallotCastRequested());
    await pumpEventQueue();
    expect(repository.voteCalls, 1);
    expect(bloc.state.ballot!.hasVoted, isTrue);
    expect(bloc.state.votedNow, isTrue);
  });
  test(
    'MOB-VOTE-003 [A] duplicate conflict from another device marks company already voted',
    () async {
      repository.failure = const AppFailure(FailureCategory.conflict);
      final bloc = await ballot();
      repository.ballotData = repository.ballotData.voted();
      bloc.add(const BallotChooseRequested('option-a'));
      bloc.add(BallotCastRequested());
      await pumpEventQueue();
      bloc.add(BallotCastRequested());
      await pumpEventQueue();
      expect(bloc.state.ballot!.hasVoted, isTrue);
      expect(bloc.state.votedNow, isFalse);
      expect(bloc.state.selectedOptionId, isNull);
      expect(bloc.state.failure, isNull);
      expect(repository.ballotReads, 2);
      expect(repository.voteCalls, 1);
    },
  );
  test('MOB-VOTE-004 [A] conflict followed by a failed read only retries the read', () async {
    final bloc = await ballot();
    repository.failure = const AppFailure(FailureCategory.conflict);
    repository.readFailure = const AppFailure(FailureCategory.network);
    bloc.add(const BallotChooseRequested('option-a'));
    bloc.add(BallotCastRequested());
    await pumpEventQueue();
    expect(bloc.state.ballot, isNull);
    expect(bloc.state.failure!.category, FailureCategory.network);
    expect(bloc.state.votedNow, isFalse);
    repository.readFailure = null;
    repository.ballotData = repository.ballotData.voted();
    bloc.add(const BallotLoadRequested());
    await pumpEventQueue();
    expect(bloc.state.ballot!.hasVoted, isTrue);
    expect(repository.voteCalls, 1);
    expect(repository.ballotReads, 3);
  });

  test('MOB-VOTE-005 [B] confirming on the deadline cannot submit a vote', () async {
    final bloc = await ballot();
    bloc.add(const BallotChooseRequested('option-a'));
    await pumpEventQueue();
    expect(bloc.state.selectedOptionId, 'option-a');
    repository.now = repository.ballotData.closesAt;
    bloc.add(BallotCastRequested());
    await pumpEventQueue();
    expect(repository.voteCalls, 0);
    expect(bloc.state.ballot!.hasVoted, isFalse);
    expect(bloc.state.selectedOptionId, isNull);
    expect(bloc.state.ballot!.phaseAt(repository.now), VotingPhase.ended);
  });

  test('MOB-VOTE-006 [A] a rejected vote with an open session never confirms a vote', () async {
    final bloc = await ballot();
    repository.failure = const AppFailure(FailureCategory.conflict);
    bloc.add(const BallotChooseRequested('option-a'));
    bloc.add(BallotCastRequested());
    await pumpEventQueue();
    expect(bloc.state.ballot!.hasVoted, isFalse);
    expect(bloc.state.selectedOptionId, isNull);
    expect(bloc.state.failure?.category, FailureCategory.conflict);
    expect(repository.voteCalls, 1);
    expect(repository.ballotReads, 2);
  });

  test('MOB-VOTE-007 [A] a failed refresh keeps the draft without implying a vote', () async {
    final bloc = await ballot();
    bloc.add(const BallotChooseRequested('option-a'));
    await pumpEventQueue();
    repository.readFailure = const AppFailure(FailureCategory.network);
    await bloc.ask(BallotRefreshRequested());
    expect(bloc.state.refreshFailure?.category, FailureCategory.network);
    expect(bloc.state.needsVoteCheck, isFalse);
    expect(bloc.state.selectedOptionId, 'option-a');
    expect(bloc.state.ballot?.hasVoted, isFalse);
    repository.readFailure = null;
    await bloc.ask(BallotRefreshRequested());
    expect(bloc.state.refreshFailure, isNull);
    expect(bloc.state.selectedOptionId, 'option-a');
    expect(repository.voteCalls, 0);
  });

  test('MOB-VOTE-008 [B] a pending refresh blocks duplicate reads and vote submission', () async {
    final bloc = await ballot();
    bloc.add(const BallotChooseRequested('option-a'));
    await pumpEventQueue();
    final pending = Completer<void>();
    repository.pendingBallot = pending.future;
    final refresh = bloc.ask(BallotRefreshRequested());
    await bloc.stream.firstWhere((state) => state.loading);
    await bloc.ask(BallotRefreshRequested());
    await bloc.ask(BallotCastRequested());
    expect(repository.ballotReads, 2);
    expect(repository.voteCalls, 0);
    repository.ballotData = repository.ballotData.voted();
    pending.complete();
    await refresh;
    expect(bloc.state.loading, isFalse);
    expect(bloc.state.selectedOptionId, isNull);
    expect(bloc.state.ballot?.hasVoted, isTrue);
    expect(repository.voteCalls, 0);
  });

  test('MOB-SURVEY-006 [A] a failed status check preserves the draft until retry', () async {
    final bloc = await survey();
    repository.failure = const AppFailure(FailureCategory.conflict);
    repository.readFailure = const AppFailure(FailureCategory.network);
    bloc.add(const SurveyFormSetNumberRequested('question-a', '4'));
    bloc.add(const SurveyFormSubmitted());
    await pumpEventQueue();
    expect(bloc.state.canEdit, isFalse);
    expect(bloc.state.survey, isNull);
    expect(bloc.state.answers['question-a']!.number, '4');
    bloc.add(const SurveyFormSubmitted());
    repository.readFailure = null;
    bloc.add(const SurveyFormLoadRequested());
    await pumpEventQueue();
    expect(bloc.state.canEdit, isTrue);
    expect(bloc.state.answers['question-a']!.number, '4');
    expect(repository.surveyCalls, 1);
    expect(repository.surveyReads, 3);
  });

  test('MOB-COMMUNITY-001 [N] paging appends results then refresh replaces the list', () async {
    final bloc = PagedBloc<int>((page) async => CommunityPage([page], 2, page, 1));
    addTearDown(bloc.close);
    bloc.add(PageRefreshRequested());
    await pumpEventQueue();
    bloc.add(const NextPageRequested());
    await pumpEventQueue();
    expect(bloc.state.items, [1, 2]);
    expect(bloc.state.hasMore, isFalse);
    bloc.add(PageRefreshRequested());
    await pumpEventQueue();
    expect(bloc.state.items, [1]);
  });
  test('MOB-COMMUNITY-002 [A] paging failure preserves already visible rows', () async {
    final bloc = PagedBloc<int>((page) async {
      if (page == 2) throw const AppFailure(FailureCategory.network);
      return const CommunityPage([1], 2, 1, 1);
    });
    addTearDown(bloc.close);
    bloc.add(PageRefreshRequested());
    await pumpEventQueue();
    bloc.add(const NextPageRequested());
    await pumpEventQueue();
    expect(bloc.state.items, [1]);
    expect(bloc.state.failure!.category, FailureCategory.network);
    expect(bloc.state.loading, isFalse);
  });
}
