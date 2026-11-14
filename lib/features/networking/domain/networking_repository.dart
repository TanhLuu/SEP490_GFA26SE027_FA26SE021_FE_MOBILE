import 'dart:typed_data';

import '../../../core/network/realtime_subscription.dart';
import '../../community/domain/community_models.dart';
import 'networking_models.dart';
import 'trade_details.dart';

/// Business Owner B2B networking: posts, partner discovery, AI recommendations, connections,
/// chat, meetings and introductions.
abstract interface class NetworkingRepository {
  /// True/false when realtime (re)connects or drops; null when only HTTP polling is available.
  Stream<bool>? get realtimeConnection;
  Future<RealtimeSubscription?> watchConversation(String conversationId, void Function() onMessage);
  Future<RealtimeSubscription?> watchRecommendations(String companyId, void Function() onUpdated);
  Future<CommunityPage<Connection>> connections(
    String companyId,
    int page, {
    String? status,
    String? direction,
    String? keyword,
    String? tenantId,
    bool messaging = false,
  });
  Future<List<ConnectionParticipant>> connectionParticipants(String companyId, String connectionId);
  Future<ConnectionDetail> connection(String companyId, String connectionId);
  Future<Connection> requestConnection(
    String companyId, {
    required String tenantId,
    required String targetCompanyId,
    required String sourceType,
    String? sourceRefId,
    String? reason,
  });
  Future<Connection> transition(String companyId, Connection connection, String command);
  Future<Conversation?> conversation(String companyId, String connectionId);
  Future<Conversation> openConversation(String companyId, String connectionId);
  Future<CommunityPage<ChatMessage>> messages(
    String companyId,
    String conversationId, {
    int page = 1,
    int size = 30,
  });
  Future<void> sendMessage(String companyId, String conversationId, String content);
  Future<void> clearConversationHistory(String companyId, String conversationId, String requestId);
  Future<void> sendMessageFiles(
    String companyId,
    String conversationId,
    String content,
    List<ChatDraftFile> files,
  );
  Future<Uint8List> attachment(String companyId, String attachmentId);
  Future<void> markRead(String companyId, String conversationId, String messageId);
  Future<CommunityPage<BusinessNeed>> companyPosts(String tenantId, String companyId, int page);
  void clearProductCategoryCache();
  Future<List<ProductCategoryNode>> productCategories();
  Future<CommunityPage<MeasurementUnit>> measurementUnits(
    int page, {
    String search = '',
    int pageSize = 20,
  });
  Future<CommunityPage<CompanyProfile>> companies(
    String tenantId,
    int page,
    String keyword, {
    String? industryId,
  });
  Future<CompanyProfile> company(String tenantId, String companyId);
  Future<CommunityPage<BusinessNeed>> needs(
    String tenantId,
    int page,
    String keyword, {
    String? needType,
    String? productCategoryId,
  });
  Future<BusinessNeed> need(String tenantId, String needId);
  Future<BusinessNeed> changePostExpiry(String company, BusinessNeed post);
  Future<CommunityPage<BusinessNeed>> myPosts(
    String companyId,
    int page, {
    String? status,
    String? productCategoryId,
  });
  Future<BusinessNeed> ownPost(String companyId, String id);
  Future<BusinessNeed> savePost(String companyId, String? id, Map<String, Object?> input);
  Future<BusinessNeed> transitionPost(String companyId, BusinessNeed post, String action);

  /// Deletes a draft; a published post is closed instead.
  Future<void> deletePost(String companyId, BusinessNeed post);
  Future<PersonalBusinessCardData> personalCard(String companyId);
  Future<CardPreview> resolveCard(String qrData);
  Future<Connection> connectFromCard(
    String companyId,
    String qrData,
    String tenantId,
    String? reason,
  );
  Future<CommunityPage<Meeting>> meetings(String companyId, int page, {String? status});
  Future<Meeting> meeting(String companyId, String meetingId);
  Future<String> createMeeting(
    String companyId,
    String connectionId, {
    required String title,
    required String meetingType,
    required DateTime startsAt,
    required DateTime endsAt,
    required List<({String companyId, String accountId})> invited,
    String? tenantId,
    String? description,
    String? meetingUrl,
    String? locationText,
  });
  Future<List<MeetingHistoryEntry>> meetingHistory(String companyId, String meetingId);
  Future<void> rescheduleMeeting(
    String companyId,
    Meeting meeting,
    DateTime startsAt,
    DateTime endsAt,
  );
  Future<CommunityPage<Introduction>> introductions(String companyId, int page, {String? status});
  Future<void> sendIntroduction(
    String companyId, {
    required String tenantId,
    required String fromCompanyId,
    required String toCompanyId,
    String? message,
  });
  Future<void> respondIntroduction(String companyId, String introductionId, bool accept);
  Future<void> respondMeeting(String companyId, String meetingId, bool accept);
  Future<void> endMeeting(String companyId, Meeting meeting, String command);
  Future<CommunityPage<RecommendedPost>> recommendedPosts(
    String companyId,
    String tenantId,
    int page, {
    String? productCategoryId,
  });
  Future<StoredRecommendations> needRecommendations(
    String companyId,
    String needId, {
    required String tenantId,
  });
  Future<CommunityPage<NeedRecommendationsSummary>> recommendationOverview(
    String companyId,
    String tenantId,
    int page,
  );
  Future<int> newRecommendationCount(String companyId, String tenantId);
  Future<String> explainRecommendation(
    String company,
    String need,
    String tenant,
    String partner,
    String requestId,
  );
  Future<void> markRecommendationsSeen(
    String companyId,
    String needId,
    String tenantId,
    List<String> companyIds,
  );
  Future<void> dismissRecommendation(String companyId, String needId, String partnerId);
  Future<void> restoreRecommendation(String companyId, String needId, String partnerId);
  Future<List<RecommendedCompany>> recommendForNeed(
    String companyId,
    String needId, {
    required String tenantId,
  });
}
