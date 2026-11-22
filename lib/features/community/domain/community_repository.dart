import 'dart:typed_data';

import 'community_models.dart';

/// Optional bounded cover loading; ordinary file downloads remain uncached.
abstract interface class ArticleCoverRepository {
  Future<Uint8List> cover(String company, String tenant, String article, String file);
}

/// Business Owner reads and commands in an association community: articles, notices, surveys
/// and voting. The tenant only selects among the Company's own memberships.
abstract interface class CommunityRepository {
  Future<List<CommunityAssociation>> associations(String companyId);
  Future<CommunityPage<ArticleSummary>> feed(String tenantId, int page);
  Future<CommunityPage<ArticleSummary>> filteredFeed(
    String tenant,
    int page,
    Map<String, String> filters,
  );
  Future<Article> article(String tenantId, String articleId);
  Future<Uint8List> articleFile(String tenant, String article, String file);
  Future<void> readArticle(String tenant, String article);
  Future<CommunityPage<MemberNotice>> notices(String tenantId, int page);
  Future<MemberNotice> notice(String tenantId, String noticeId);
  Future<void> readNotice(String tenantId, String noticeId);
  Future<CommunityPage<SurveySummary>> surveys(
    String tenantId,
    int page, {
    String view = 'pending',
  });
  Future<SurveyParticipation> survey(String tenantId, String surveyId);
  Future<DateTime?> submitSurvey(String tenantId, String surveyId, List<SurveyAnswer> answers);
  Future<CommunityPage<VotingSummary>> votingSessions(
    String tenantId,
    int page, {
    String view = 'pending',
  });
  Future<VotingParticipation> ballot(String tenantId, String sessionId);
  Future<void> castVote(String tenantId, String sessionId, String votingOptionId);
  Future<VotingResults> publishedResults(String tenantId, String sessionId);
}
