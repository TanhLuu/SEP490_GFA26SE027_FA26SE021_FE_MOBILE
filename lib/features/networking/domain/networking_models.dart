// B2B Networking DTOs (b2b-networking-service, camelCase JSON) as read by the BUSINESS_OWNER
// participant surface through the Gateway. Parsing fails closed on missing identifiers.
import '../../../core/error/app_failure.dart';

Map<String, dynamic> _map(Object? value) {
  if (value is! Map) throw const AppFailure(FailureCategory.unexpected);
  return Map<String, dynamic>.from(value);
}

List<Map<String, dynamic>> _list(Object? value) {
  if (value is! List) throw const AppFailure(FailureCategory.unexpected);
  return value.map(_map).toList();
}

String _string(Map<String, dynamic> row, String key) {
  final value = row[key];
  if (value is! String || value.isEmpty) throw const AppFailure(FailureCategory.unexpected);
  return value;
}

String? _optional(Map<String, dynamic> row, String key) {
  final value = row[key];
  return value is String && value.isNotEmpty ? value : null;
}

DateTime? _date(Map<String, dynamic> row, String key) {
  final value = row[key];
  return value is String ? DateTime.tryParse(value) : null;
}

int _int(Map<String, dynamic> row, String key) {
  final value = row[key];
  if (value is! num) throw const AppFailure(FailureCategory.unexpected);
  return value.toInt();
}

bool _same(String a, String b) => a.toLowerCase() == b.toLowerCase();

// ── AI partner recommendations ──────────────────────────────────────────────────────────

/// A member company the Backend ranked for one of the Company's own needs. Ranking is keyword
/// relevance computed by the AI Service (no generative model); results are advisory.
final class RecommendedCompany {
  const RecommendedCompany({
    required this.company,
    required this.rank,
    required this.score,
    this.isNew = false,
    this.scoreKind = 'LEXICAL_FTS',
    this.firstRecommendedAt,
  });

  factory RecommendedCompany.fromJson(Map<String, dynamic> row) {
    final score = row['lexicalScore'];
    if (score is! num || !score.isFinite || score < 0) {
      throw const AppFailure(FailureCategory.unexpected);
    }
    return RecommendedCompany(
      company: CompanyProfile.fromJson(row),
      rank: _int(row, 'rank'),
      score: score.toDouble(),
      scoreKind: row['scoreKind'] == 'EMBEDDING_COSINE' ? 'EMBEDDING_COSINE' : 'LEXICAL_FTS',
      isNew: row['isNew'] == true,
      firstRecommendedAt: _date(row, 'firstRecommendedAt'),
    );
  }

  final CompanyProfile company;
  final int rank;
  final double score;
  final String scoreKind;

  /// Suggested for the need and not yet seen by the owner (stored need lists only).
  final bool isNew;
  final DateTime? firstRecommendedAt;
}

/// Stored suggestions the Backend keeps current in the background (no AI call when read).
/// `pending` before the first list; `refreshing` while a newer one is computed; `lastErrorCode`
/// explains a failed refresh while the previous list is still shown.
final class StoredRecommendations {
  const StoredRecommendations({
    required this.pending,
    required this.refreshing,
    required this.items,
    this.generatedAt,
    this.lastErrorCode,
  });

  factory StoredRecommendations.fromJson(Object? json) {
    final row = _map(json);
    return StoredRecommendations(
      pending: _string(row, 'status') == 'PENDING',
      refreshing: row['refreshing'] == true,
      generatedAt: _date(row, 'generatedAt'),
      lastErrorCode: _optional(row, 'lastErrorCode'),
      items: recommendationsFromJson(row),
    );
  }

  final bool pending;
  final bool refreshing;
  final DateTime? generatedAt;
  final String? lastErrorCode;
  final List<RecommendedCompany> items;

  bool get waiting => pending || refreshing;
  StoredRecommendations without(String companyId) => StoredRecommendations(
    pending: pending,
    refreshing: true,
    generatedAt: generatedAt,
    lastErrorCode: lastErrorCode,
    items: [
      for (final item in items)
        if (!_same(item.company.companyId, companyId)) item,
    ],
  );
}

/// One of the Company's active needs with its top suggestions (the "AI suggestions" overview).
final class NeedRecommendationsSummary {
  const NeedRecommendationsSummary({
    required this.businessNeedId,
    required this.title,
    required this.needType,
    required this.newCount,
    required this.recommendations,
  });

  factory NeedRecommendationsSummary.fromJson(Map<String, dynamic> row) =>
      NeedRecommendationsSummary(
        businessNeedId: _string(row, 'businessNeedId'),
        title: _string(row, 'title'),
        needType: _string(row, 'needType'),
        newCount: _int(row, 'newCount'),
        recommendations: StoredRecommendations.fromJson(row['recommendations']),
      );

  final String businessNeedId;
  final String title;
  final String needType;
  final int newCount;
  final StoredRecommendations recommendations;
}

/// `RecommendationsView.items`, best first.
List<RecommendedCompany> recommendationsFromJson(Object? json) =>
    [for (final row in _list(_map(json)['items'])) RecommendedCompany.fromJson(row)]
      ..sort((a, b) => a.rank.compareTo(b.rank));

// ── Directory and discovery ─────────────────────────────────────────────────────────────

final class CompanyProfile {
  const CompanyProfile({
    required this.companyId,
    required this.displayName,
    this.description,
    this.industries = const [],
    this.capabilities = const [],
  });

  factory CompanyProfile.fromJson(Map<String, dynamic> row) => CompanyProfile(
    companyId: _string(row, 'companyId'),
    displayName: _string(row, 'displayName'),
    description: _optional(row, 'description'),
    industries: [
      for (final item in _list(row['industries'] ?? const []))
        _optional(item, 'industryName') ?? '',
    ].where((name) => name.isNotEmpty).toList(),
    capabilities: [
      for (final item in _list(row['capabilities'] ?? const [])) _optional(item, 'name') ?? '',
    ].where((name) => name.isNotEmpty).toList(),
  );

  final String companyId;
  final String displayName;
  final String? description;
  final List<String> industries;
  final List<String> capabilities;
}

final class BusinessNeed {
  const BusinessNeed({
    required this.businessNeedId,
    required this.companyId,
    required this.title,
    required this.description,
    required this.needType,
    required this.visibility,
    required this.status,
    this.validUntil,
    this.validFrom,
    this.version = 0,
    this.associationScopeTenantIds = const [],
  });

  factory BusinessNeed.fromJson(Map<String, dynamic> row) => BusinessNeed(
    businessNeedId: _string(row, 'businessNeedId'),
    companyId: _string(row, 'companyId'),
    title: _string(row, 'title'),
    description: _optional(row, 'description') ?? '',
    needType: _string(row, 'needType'),
    visibility: _string(row, 'visibility'),
    status: _string(row, 'status'),
    validUntil: _date(row, 'validUntil'),
    validFrom: _date(row, 'validFrom'),
    version: (row['version'] as num?)?.toInt() ?? 0,
    associationScopeTenantIds: (row['associationScopeTenantIds'] as List? ?? const [])
        .cast<String>(),
  );

  final String businessNeedId;
  final String companyId;
  final String title;
  final String description;
  final String needType;
  final String visibility;
  final String status;
  final DateTime? validUntil;
  final DateTime? validFrom;
  final int version;
  final List<String> associationScopeTenantIds;
}

// ── Connections ─────────────────────────────────────────────────────────────────────────

final class Connection {
  const Connection({
    required this.connectionId,
    required this.companyAId,
    required this.companyBId,
    required this.requestedByCompanyId,
    required this.status,
    required this.version,
    this.requestedAt,
    this.connectedAt,
    this.closedAt,
  });

  factory Connection.fromJson(Map<String, dynamic> row) => Connection(
    connectionId: _string(row, 'connectionId'),
    companyAId: _string(row, 'companyAId'),
    companyBId: _string(row, 'companyBId'),
    requestedByCompanyId: _string(row, 'requestedByCompanyId'),
    status: _string(row, 'status'),
    version: _int(row, 'version'),
    requestedAt: _date(row, 'requestedAt'),
    connectedAt: _date(row, 'connectedAt'),
    closedAt: _date(row, 'closedAt'),
  );

  final String connectionId;
  final String companyAId;
  final String companyBId;
  final String requestedByCompanyId;
  final String status;
  final int version;
  final DateTime? requestedAt;
  final DateTime? connectedAt;
  final DateTime? closedAt;

  /// The other company of the connection, seen from [own].
  String counterpartOf(String own) => _same(companyAId, own) ? companyBId : companyAId;

  /// Only the recipient of a PENDING request may accept or decline it.
  bool incomingFor(String own) => !_same(requestedByCompanyId, own);
}

final class ConnectionHistoryEntry {
  const ConnectionHistoryEntry({
    required this.id,
    required this.toStatus,
    this.fromStatus,
    this.changedByAccountId,
    this.changedByAccountName,
    this.reason,
    this.occurredAt,
  });

  factory ConnectionHistoryEntry.fromJson(Map<String, dynamic> row) => ConnectionHistoryEntry(
    id: _string(row, 'connectionHistoryId'),
    toStatus: _string(row, 'toStatus'),
    fromStatus: _optional(row, 'fromStatus'),
    changedByAccountId: _optional(row, 'changedByAccountId'),
    changedByAccountName: _optional(row, 'changedByAccountName'),
    reason: _optional(row, 'reason'),
    occurredAt: _date(row, 'occurredAt'),
  );

  final String id;
  final String toStatus;
  final String? fromStatus;
  final String? changedByAccountId;
  final String? changedByAccountName;
  final String? reason;
  final DateTime? occurredAt;
}

final class ConnectionDetail {
  const ConnectionDetail(this.connection, this.history);
  final Connection connection;
  final List<ConnectionHistoryEntry> history;
}

// ── Private conversation ────────────────────────────────────────────────────────────────

final class Conversation {
  const Conversation(this.conversationId, this.status);
  factory Conversation.fromJson(Map<String, dynamic> row) =>
      Conversation(_string(row, 'conversationId'), _optional(row, 'status') ?? 'ACTIVE');
  final String conversationId;
  final String status;
}

final class ChatMessage {
  const ChatMessage({
    required this.messageId,
    required this.senderAccountId,
    this.senderName,
    required this.senderCompanyId,
    required this.content,
    required this.attachmentCount,
    this.sentAt,
    this.deleted = false,
    this.readAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> row) {
    final receipt = row['ownReceipt'];
    return ChatMessage(
      messageId: _string(row, 'messageId'),
      senderAccountId: _string(row, 'senderAccountId'),
      senderName: _optional(row, 'senderName'),
      senderCompanyId: _string(row, 'senderCompanyId'),
      content: _optional(row, 'content') ?? '',
      attachmentCount: row['attachments'] is List ? (row['attachments'] as List).length : 0,
      sentAt: _date(row, 'sentAt'),
      deleted: row['deletedAt'] != null,
      readAt: receipt is Map ? _date(_map(receipt), 'readAt') : null,
    );
  }

  final String messageId;
  final String senderAccountId;
  final String? senderName;
  final String senderCompanyId;
  final String content;
  final int attachmentCount;
  final DateTime? sentAt;
  final bool deleted;

  /// The signed-in account's own read receipt (the partner's read state is not disclosed).
  final DateTime? readAt;

  bool sentBy(String companyId) => _same(senderCompanyId, companyId);
}

/// Counterparty representatives the Backend has already disclosed to this participant: who sent
/// the pending request (when they requested) or accepted it (when we requested), and senders of
/// their messages. There is no representative directory API.
List<String> counterpartAccounts(
  Connection connection,
  String own,
  List<ConnectionHistoryEntry> history,
  List<ChatMessage> messages,
) {
  final theyRequested = connection.incomingFor(own);
  final ids = <String>{
    for (final entry in history)
      if (entry.changedByAccountId != null &&
          (theyRequested ? entry.toStatus == 'PENDING' : entry.toStatus == 'CONNECTED'))
        entry.changedByAccountId!.toLowerCase(),
    for (final message in messages)
      if (!message.sentBy(own)) message.senderAccountId.toLowerCase(),
  };
  return ids.toList();
}

// ── Meetings ────────────────────────────────────────────────────────────────────────────

final class MeetingParticipant {
  const MeetingParticipant(
    this.companyId,
    this.accountId,
    this.responseStatus, {
    this.accountName,
    this.companyName,
  });
  final String? accountName;
  final String? companyName;
  final String companyId;
  final String accountId;
  final String responseStatus;
}

final class Meeting {
  const Meeting({
    required this.meetingId,
    required this.connectionId,
    required this.title,
    required this.meetingType,
    required this.status,
    required this.version,
    required this.createdByAccountId,
    this.startsAt,
    this.endsAt,
    this.description,
    this.locationText,
    this.meetingUrl,
    this.participants = const [],
  });

  factory Meeting.fromJson(Map<String, dynamic> row, [List<MeetingParticipant>? participants]) =>
      Meeting(
        meetingId: _string(row, 'meetingId'),
        connectionId: _string(row, 'connectionId'),
        title: _string(row, 'title'),
        meetingType: _string(row, 'meetingType'),
        status: _string(row, 'status'),
        version: _int(row, 'version'),
        createdByAccountId: _string(row, 'createdByAccountId'),
        startsAt: _date(row, 'startsAt'),
        endsAt: _date(row, 'endsAt'),
        description: _optional(row, 'description'),
        locationText: _optional(row, 'locationText'),
        meetingUrl: _optional(row, 'meetingUrl'),
        participants: participants ?? const [],
      );

  factory Meeting.detailFromJson(Object? value) {
    final row = _map(value);
    return Meeting.fromJson(_map(row['meeting']), [
      for (final item in _list(row['participants']))
        MeetingParticipant(
          _string(item, 'companyId'),
          _string(item, 'accountId'),
          _string(item, 'responseStatus'),
          accountName: _optional(item, 'accountName'),
          companyName: _optional(item, 'companyName'),
        ),
    ]);
  }

  final String meetingId;
  final String connectionId;
  final String title;
  final String meetingType;
  final String status;
  final int version;
  final String createdByAccountId;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final String? description;
  final String? locationText;
  final String? meetingUrl;
  final List<MeetingParticipant> participants;

  bool get active => status == 'PROPOSED' || status == 'CONFIRMED';

  MeetingParticipant? participantFor(String? accountId) {
    if (accountId == null) return null;
    for (final participant in participants) {
      if (_same(participant.accountId, accountId)) return participant;
    }
    return null;
  }

  /// Completion is allowed only for a CONFIRMED meeting whose start time has passed.
  bool completableAt(DateTime now) =>
      status == 'CONFIRMED' && startsAt != null && !now.isBefore(startsAt!);
}

// ── Outcomes ────────────────────────────────────────────────────────────────────────────

final class OutcomeConfirmation {
  const OutcomeConfirmation(this.companyId, this.status, this.comment);
  final String companyId;
  final String status;
  final String? comment;
}

final class ConnectionOutcome {
  const ConnectionOutcome({
    required this.outcomeId,
    required this.reportedByCompanyId,
    required this.outcomeType,
    required this.bilaterallyConfirmed,
    this.summary,
    this.reportedAt,
    this.counterpartyStatus,
    this.confirmations = const [],
  });

  factory ConnectionOutcome.fromJson(Map<String, dynamic> row) => ConnectionOutcome(
    outcomeId: _string(row, 'connectionOutcomeId'),
    reportedByCompanyId: _string(row, 'reportedByCompanyId'),
    outcomeType: _string(row, 'outcomeType'),
    bilaterallyConfirmed: row['isBilaterallyConfirmed'] == true,
    summary: _optional(row, 'summary'),
    reportedAt: _date(row, 'reportedAt'),
    counterpartyStatus: _optional(row, 'counterpartyConfirmationStatus'),
    confirmations: [
      for (final item in _list(row['confirmations'] ?? const []))
        OutcomeConfirmation(
          _string(item, 'companyId'),
          _string(item, 'status'),
          _optional(item, 'comment'),
        ),
    ],
  );

  final String outcomeId;
  final String reportedByCompanyId;
  final String outcomeType;
  final bool bilaterallyConfirmed;
  final String? summary;
  final DateTime? reportedAt;
  final String? counterpartyStatus;
  final List<OutcomeConfirmation> confirmations;

  bool reportedBy(String companyId) => _same(reportedByCompanyId, companyId);
  bool answeredBy(String companyId) =>
      confirmations.any((item) => _same(item.companyId, companyId));
}

// ── Business cards (distinct from the event check-in QR) ───────────────────────────────

final class BusinessCard {
  const BusinessCard({
    required this.businessCardId,
    required this.displayName,
    required this.status,
    this.positionTitle,
    this.issuedAt,
    this.expiresAt,
  });

  factory BusinessCard.fromJson(Map<String, dynamic> row) => BusinessCard(
    businessCardId: _string(row, 'businessCardId'),
    displayName: _string(row, 'displayName'),
    status: _string(row, 'status'),
    positionTitle: _optional(row, 'positionTitle'),
    issuedAt: _date(row, 'issuedAt'),
    expiresAt: _date(row, 'expiresAt'),
  );

  final String businessCardId;
  final String displayName;
  final String status;
  final String? positionTitle;
  final DateTime? issuedAt;
  final DateTime? expiresAt;
}

/// Returned once at issuance; the QR token can never be read again afterwards.
final class IssuedCard {
  const IssuedCard(this.card, this._qrToken);

  factory IssuedCard.fromJson(Object? value) {
    final row = _map(value);
    return IssuedCard(BusinessCard.fromJson(_map(row['card'])), _string(row, 'qrToken'));
  }

  final BusinessCard card;
  final String _qrToken;

  /// Rendered as a QR image only; never logged.
  String get qrData => _qrToken;

  @override
  String toString() => 'IssuedCard(${card.businessCardId}, qrToken: <redacted>)';
}

final class CardPreview {
  const CardPreview({
    required this.companyId,
    required this.displayName,
    required this.companyDisplayName,
    this.positionTitle,
  });

  factory CardPreview.fromJson(Object? value) {
    final row = _map(value);
    return CardPreview(
      companyId: _string(row, 'companyId'),
      displayName: _string(row, 'displayName'),
      companyDisplayName: _optional(row, 'companyDisplayName') ?? '',
      positionTitle: _optional(row, 'positionTitle'),
    );
  }

  final String companyId;
  final String displayName;
  final String companyDisplayName;
  final String? positionTitle;
}

final class SavedPost {
  const SavedPost(this.savedPostId, this.businessNeedId, this.title, this.savedAt);
  factory SavedPost.fromJson(Map<String, dynamic> row) => SavedPost(
    _string(row, 'savedPostId'),
    _string(row, 'businessNeedId'),
    _string(row, 'title'),
    _date(row, 'savedAt'),
  );
  final String savedPostId, businessNeedId, title;
  final DateTime? savedAt;
}

class RecommendedPost {
  const RecommendedPost({
    required this.businessNeedId,
    required this.companyName,
    required this.title,
    required this.description,
    required this.needType,
  });
  final String businessNeedId, companyName, title, description, needType;
  factory RecommendedPost.fromJson(Map<String, dynamic> row) => RecommendedPost(
    businessNeedId: _string(row, 'businessNeedId'),
    companyName: _string(row, 'companyName'),
    title: _string(row, 'title'),
    description: _string(row, 'description'),
    needType: _string(row, 'needType'),
  );
}
