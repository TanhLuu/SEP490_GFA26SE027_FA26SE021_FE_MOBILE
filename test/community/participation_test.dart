import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/domain/community_repository.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/presentation/bloc/community_cubits.dart';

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
  Future<SurveyFormCubit> survey() async {
    final cubit = SurveyFormCubit(repository, 'tenant-a', 'survey-a');
    addTearDown(cubit.close);
    await cubit.load();
    return cubit;
  }

  Future<BallotCubit> ballot() async {
    final cubit = BallotCubit(repository, 'tenant-a', 'vote-a');
    addTearDown(cubit.close);
    await cubit.load();
    return cubit;
  }

  test('MOB-SURVEY-001 [A] unanswered required question is blocked without sending', () async {
    final cubit = await survey();
    await cubit.submit();
    expect(cubit.state.errors, contains('question-a'));
    expect(repository.surveyCalls, 0);
  });
  test('MOB-SURVEY-002 [B] rating upper bound five is accepted only once', () async {
    final cubit = await survey();
    cubit.setNumber('question-a', '5');
    await cubit.submit();
    await cubit.submit();
    expect(repository.sent.single.numberValue, 5);
    expect(repository.surveyCalls, 1);
    expect(cubit.state.submitted, isTrue);
  });
  test('MOB-SURVEY-003 [B] rating six is rejected and draft preserved', () async {
    final cubit = await survey();
    cubit.setNumber('question-a', '6');
    await cubit.submit();
    expect(cubit.state.errors, contains('question-a'));
    expect(cubit.state.answers['question-a']!.number, '6');
    expect(repository.surveyCalls, 0);
  });
  test('MOB-SURVEY-004 [A] network failure retains answer so user can retry', () async {
    repository.failure = const AppFailure(FailureCategory.network);
    final cubit = await survey();
    cubit.setNumber('question-a', '3');
    await cubit.submit();
    expect(cubit.state.submitted, isFalse);
    expect(cubit.state.answers['question-a']!.number, '3');
    repository.failure = null;
    await cubit.submit();
    expect(cubit.state.submitted, isTrue);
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
    final cubit = await survey();
    cubit.setNumber('question-a', '12,50');
    await cubit.submit();
    expect(repository.sent.single.numberValue, 12.5);
  });
  test('MOB-VOTE-001 [A] no selected option means no vote request', () async {
    final cubit = await ballot();
    await cubit.cast();
    expect(repository.voteCalls, 0);
  });
  test('MOB-VOTE-002 [N] successfully voted company cannot cast a second vote', () async {
    final cubit = await ballot();
    cubit.choose('option-a');
    await cubit.cast();
    await cubit.cast();
    expect(repository.voteCalls, 1);
    expect(cubit.state.ballot!.hasVoted, isTrue);
    expect(cubit.state.votedNow, isTrue);
  });
  test(
    'MOB-VOTE-003 [A] duplicate conflict from another device marks company already voted',
    () async {
      repository.failure = const AppFailure(FailureCategory.conflict);
      final cubit = await ballot();
      cubit.choose('option-a');
      await cubit.cast();
      await cubit.cast();
      expect(cubit.state.ballot!.hasVoted, isTrue);
      expect(repository.voteCalls, 1);
    },
  );
  test('MOB-COMMUNITY-001 [N] paging appends results then refresh replaces the list', () async {
    final cubit = PagedCubit<int>((page) async => CommunityPage([page], 2, page, 1));
    addTearDown(cubit.close);
    await cubit.refresh();
    await cubit.loadMore();
    expect(cubit.state.items, [1, 2]);
    expect(cubit.state.hasMore, isFalse);
    await cubit.refresh();
    expect(cubit.state.items, [1]);
  });
  test('MOB-COMMUNITY-002 [A] paging failure preserves already visible rows', () async {
    final cubit = PagedCubit<int>((page) async {
      if (page == 2) throw const AppFailure(FailureCategory.network);
      return const CommunityPage([1], 2, 1, 1);
    });
    addTearDown(cubit.close);
    await cubit.refresh();
    await cubit.loadMore();
    expect(cubit.state.items, [1]);
    expect(cubit.state.failure!.category, FailureCategory.network);
    expect(cubit.state.loading, isFalse);
  });
}
