import 'package:bizconnect_mobile/core/bloc/paged_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/domain/community_repository.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/presentation/bloc/community_blocs.dart';

class FakeCommunity implements CommunityRepository {
  List<SurveyAnswer> sent = [];
  int surveyCalls = 0, voteCalls = 0;
  AppFailure? failure;
  SurveyParticipation surveyData = const SurveyParticipation(
    surveyId: 'survey-a',
    title: 'Khảo sát',
    anonymousResponse: true,
    questions: [
      SurveyQuestion(
        questionId: 'question-a',
        questionText: 'Đánh giá',
        type: SurveyQuestionType.rating,
        isRequired: true,
      ),
    ],
  );
  VotingParticipation ballotData = VotingParticipation(
    votingSessionId: 'vote-a',
    title: 'Biểu quyết',
    status: 'OPEN',
    hasVoted: false,
    opensAt: DateTime.utc(2026, 10, 29),
    closesAt: DateTime.utc(2026, 10, 30),
    options: const [VotingOption('option-a', 'Đồng ý')],
  );
  @override
  Future<SurveyParticipation> survey(String tenantId, String surveyId) async => surveyData;
  @override
  Future<DateTime?> submitSurvey(
    String tenantId,
    String surveyId,
    List<SurveyAnswer> answers,
  ) async {
    surveyCalls++;
    if (failure != null) throw failure!;
    sent = answers;
    return DateTime.utc(2026, 10, 29);
  }

  @override
  Future<VotingParticipation> ballot(String tenantId, String sessionId) async => ballotData;
  @override
  Future<void> castVote(String tenantId, String sessionId, String votingOptionId) async {
    voteCalls++;
    if (failure != null) throw failure!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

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
    final bloc = BallotBloc(repository, 'tenant-a', 'vote-a');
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
      bloc.add(const BallotChooseRequested('option-a'));
      bloc.add(BallotCastRequested());
      await pumpEventQueue();
      bloc.add(BallotCastRequested());
      await pumpEventQueue();
      expect(bloc.state.ballot!.hasVoted, isTrue);
      expect(repository.voteCalls, 1);
    },
  );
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
