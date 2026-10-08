import '../../../core/error/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json_readers.dart';
import '../../community/domain/community_models.dart';
import '../domain/networking_models.dart';

const _b2b = '/b2b-networking/api';
String _company(String companyId) => '$_b2b/companies/${Uri.encodeComponent(companyId)}/b2b';
String _tenant(String tenantId) => '$_b2b/tenants/${Uri.encodeComponent(tenantId)}/b2b';
String _id(String value) => Uri.encodeComponent(value);

/// BUSINESS_OWNER B2B participant calls through the Gateway. The Company comes from IAM
/// company-access; the tenant is only a selector among the Company's own memberships. B2B
/// commands are never replayed after a session refresh (the Backend does not deduplicate them).
class NetworkingRepository {
  const NetworkingRepository(this.api);
  final ApiClient api;

  Future<CommunityPage<T>> _page<T>(
    String path,
    int page,
    T Function(Map<String, dynamic>) item, {
    Map<String, Object?> query = const {},
    int pageSize = 20,
  }) async => CommunityPage.fromJson(
    await api.get(path, query: {'page': page, 'pageSize': pageSize, ...query}, authenticated: true),
    item,
  );

  Future<dynamic> _post(String path, [Object? body]) =>
      api.post(path, body: body ?? const {}, authenticated: true, replayOnUnauthorized: false);

  String? _keyword(String keyword) => keyword.trim().isEmpty ? null : keyword.trim();

  // ── Directory and discovery (tenant-scoped, BUSINESS_OWNER only)
  Future<CommunityPage<CompanyProfile>> companies(String tenantId, int page, String keyword) =>
      _page(
        '${_tenant(tenantId)}/companies',
        page,
        CompanyProfile.fromJson,
        query: {'keyword': _keyword(keyword)},
      );
  Future<CompanyProfile> company(String tenantId, String companyId) async =>
      CompanyProfile.fromJson(
        jsonObject(
          await api.get('${_tenant(tenantId)}/companies/${_id(companyId)}', authenticated: true),
        ),
      );
  Future<CommunityPage<BusinessNeed>> needs(String tenantId, int page, String keyword) => _page(
    '${_tenant(tenantId)}/needs',
    page,
    BusinessNeed.fromJson,
    query: {'keyword': _keyword(keyword)},
  );
  Future<BusinessNeed> need(String tenantId, String needId) async => BusinessNeed.fromJson(
    jsonObject(await api.get('${_tenant(tenantId)}/needs/${_id(needId)}', authenticated: true)),
  );
  Future<CommunityPage<TradeOpportunity>> opportunities(String tenantId, int page) =>
      _page('${_tenant(tenantId)}/opportunities', page, TradeOpportunity.fromJson);
  Future<TradeOpportunity> opportunity(String tenantId, String id) async =>
      TradeOpportunity.fromJson(
        jsonObject(
          await api.get('${_tenant(tenantId)}/opportunities/${_id(id)}', authenticated: true),
        ),
      );

  /// Saves a discoverable need (`BUSINESS_NEED`) or opportunity (`TRADE_OPPORTUNITY`).
  Future<void> save(String companyId, String objectType, String objectId) => _post(
    '${_company(companyId)}/saved-opportunities',
    {'objectType': objectType, 'objectId': objectId},
  );

  // ── Connections
  Future<CommunityPage<Connection>> connections(String companyId, int page) =>
      _page('${_company(companyId)}/connections', page, Connection.fromJson);
  Future<ConnectionDetail> connection(String companyId, String connectionId) async {
    final base = '${_company(companyId)}/connections/${_id(connectionId)}';
    final detail = jsonObject(
      await api.get(base, query: {'contextPage': 1, 'contextPageSize': 20}, authenticated: true),
    );
    final history = CommunityPage.fromJson(
      await api.get('$base/history', query: {'page': 1, 'pageSize': 50}, authenticated: true),
      ConnectionHistoryEntry.fromJson,
    );
    return ConnectionDetail(Connection.fromJson(jsonObject(detail['connection'])), history.items);
  }

  Future<Connection> requestConnection(
    String companyId, {
    required String tenantId,
    required String targetCompanyId,
    required String sourceType,
    String? sourceRefId,
    String? reason,
  }) async => Connection.fromJson(
    jsonObject(
      await _post('${_company(companyId)}/connections', {
        'targetCompanyId': targetCompanyId,
        'tenantId': tenantId,
        'sourceType': sourceType,
        'sourceRefId': sourceRefId,
        'reason': reason,
      }),
    ),
  );

  /// `accept` / `decline` (recipient, PENDING), `close` (CONNECTED), `block` (PENDING/CONNECTED).
  Future<Connection> transition(
    String companyId,
    Connection connection,
    String command, {
    String? reason,
  }) async => Connection.fromJson(
    jsonObject(
      await _post('${_company(companyId)}/connections/${_id(connection.connectionId)}/$command', {
        'expectedVersion': connection.version,
        'reason': reason,
      }),
    ),
  );

  // ── Private conversation (connection participants only; enforced by the Backend)
  Future<Conversation?> conversation(String companyId, String connectionId) async {
    try {
      return Conversation.fromJson(
        jsonObject(
          await api.get(
            '${_company(companyId)}/connections/${_id(connectionId)}/conversation',
            authenticated: true,
          ),
        ),
      );
    } on AppFailure catch (failure) {
      if (failure.category == FailureCategory.notFound) return null;
      rethrow;
    }
  }

  Future<Conversation> openConversation(String companyId, String connectionId) async =>
      Conversation.fromJson(
        jsonObject(
          await _post('${_company(companyId)}/connections/${_id(connectionId)}/conversation'),
        ),
      );

  /// Newest first, as returned by the Backend.
  Future<List<ChatMessage>> messages(
    String companyId,
    String conversationId, {
    int size = 50,
  }) async => (await _page(
    '${_company(companyId)}/conversations/${_id(conversationId)}/messages',
    1,
    ChatMessage.fromJson,
    pageSize: size,
  )).items;

  Future<void> sendMessage(String companyId, String conversationId, String content) => _post(
    '${_company(companyId)}/conversations/${_id(conversationId)}/messages',
    {'messageType': 'TEXT', 'content': content},
  );

  Future<void> markRead(String companyId, String conversationId, String messageId) => _post(
    '${_company(companyId)}/conversations/${_id(conversationId)}/messages/${_id(messageId)}/read',
  );

  // ── Meetings
  Future<CommunityPage<Meeting>> meetings(String companyId, int page) =>
      _page('${_company(companyId)}/meetings', page, (row) => Meeting.fromJson(row));
  Future<Meeting> meeting(String companyId, String meetingId) async => Meeting.detailFromJson(
    await api.get('${_company(companyId)}/meetings/${_id(meetingId)}', authenticated: true),
  );
  Future<String> createMeeting(
    String companyId,
    String connectionId, {
    required String title,
    required String meetingType,
    required DateTime startsAt,
    required DateTime endsAt,
    required List<({String companyId, String accountId})> invited,
    String? description,
    String? meetingUrl,
    String? locationText,
  }) async {
    final row = jsonObject(
      await _post('${_company(companyId)}/connections/${_id(connectionId)}/meetings', {
        'title': title,
        'description': description,
        'meetingType': meetingType,
        'meetingUrl': meetingType == 'ONLINE' ? meetingUrl : null,
        'locationText': meetingType == 'OFFLINE' ? locationText : null,
        'startsAt': startsAt.toUtc().toIso8601String(),
        'endsAt': endsAt.toUtc().toIso8601String(),
        'invitedParticipants': [
          for (final p in invited) {'companyId': p.companyId, 'accountId': p.accountId},
        ],
      }),
    );
    return textOf(row, 'meetingId');
  }

  Future<void> respondMeeting(String companyId, String meetingId, bool accept) =>
      _post('${_company(companyId)}/meetings/${_id(meetingId)}/${accept ? 'accept' : 'decline'}');
  Future<void> endMeeting(String companyId, Meeting meeting, String command) => _post(
    '${_company(companyId)}/meetings/${_id(meeting.meetingId)}/$command',
    {'expectedVersion': meeting.version},
  );

  // ── Outcomes
  Future<List<ConnectionOutcome>> outcomes(String companyId, String connectionId) async =>
      (await _page(
        '${_company(companyId)}/connections/${_id(connectionId)}/outcomes',
        1,
        ConnectionOutcome.fromJson,
        pageSize: 50,
      )).items;
  Future<void> reportOutcome(String companyId, String connectionId, String type, String? summary) =>
      _post('${_company(companyId)}/connections/${_id(connectionId)}/outcomes', {
        'outcomeType': type,
        'summary': summary,
      });
  Future<void> respondOutcome(String companyId, String outcomeId, String status, String? comment) =>
      _post('${_company(companyId)}/outcomes/${_id(outcomeId)}/responses', {
        'status': status,
        'comment': comment,
      });

  // ── Business cards
  Future<CommunityPage<BusinessCard>> cards(String companyId, int page) =>
      _page('${_company(companyId)}/business-cards', page, BusinessCard.fromJson);
  Future<IssuedCard> issueCard(String companyId, String displayName, String? positionTitle) async =>
      IssuedCard.fromJson(
        await _post('${_company(companyId)}/business-cards', {
          'displayName': displayName,
          'positionTitle': positionTitle,
        }),
      );
  Future<void> revokeCard(String companyId, String cardId) =>
      _post('${_company(companyId)}/business-cards/${_id(cardId)}/revoke');

  /// The token travels in the body, never in the URL.
  Future<CardPreview> resolveCard(String qrToken, String tenantId) async => CardPreview.fromJson(
    await _post('$_b2b/b2b/business-cards/resolve', {'qrToken': qrToken, 'tenantId': tenantId}),
  );
  Future<Connection> connectFromCard(
    String companyId,
    String qrToken,
    String tenantId,
    String? reason,
  ) async => Connection.fromJson(
    jsonObject(
      await _post('${_company(companyId)}/business-cards/connection-requests', {
        'qrToken': qrToken,
        'tenantId': tenantId,
        'reason': reason,
      }),
    ),
  );
}
