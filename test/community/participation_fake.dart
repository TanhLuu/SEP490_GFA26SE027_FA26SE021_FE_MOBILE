import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/domain/community_repository.dart';

class FakeCommunity implements CommunityRepository {
  List<SurveyAnswer> sent = [];
  int surveyCalls = 0, voteCalls = 0;
  int ballotReads = 0, surveyReads = 0, resultReads = 0;
  DateTime now = DateTime.utc(2026, 10, 29, 12);
  bool duplicateSurvey = false;
  Future<void>? pendingVote, pendingBallot;
  AppFailure? readFailure, resultFailure;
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
  Future<SurveyParticipation> survey(String tenantId, String surveyId) async {
    surveyReads++;
    if (readFailure != null) throw readFailure!;
    return surveyData;
  }

  @override
  Future<DateTime?> submitSurvey(
    String tenantId,
    String surveyId,
    List<SurveyAnswer> answers,
  ) async {
    surveyCalls++;
    if (failure != null) throw failure!;
    sent = answers;
    if (duplicateSurvey) return null;
    return DateTime.utc(2026, 10, 29);
  }

  @override
  Future<VotingParticipation> ballot(String tenantId, String sessionId) async {
    ballotReads++;
    if (pendingBallot != null) await pendingBallot;
    if (readFailure != null) throw readFailure!;
    return ballotData;
  }

  @override
  Future<VotingResults> publishedResults(String tenantId, String sessionId) async {
    resultReads++;
    if (resultFailure != null) throw resultFailure!;
    return const VotingResults(
      totalEligible: 10,
      totalVotesCast: 7,
      turnoutPercentage: 70,
      options: [],
    );
  }

  @override
  Future<void> castVote(String tenantId, String sessionId, String votingOptionId) async {
    voteCalls++;
    if (pendingVote != null) await pendingVote;
    if (failure != null) throw failure!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
