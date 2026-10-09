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
  );

  final String businessNeedId;
  final String companyId;
  final String title;
  final String description;
  final String needType;
  final String visibility;
  final String status;
  final DateTime? validUntil;
}

final class Requirement {
  const Requirement(this.type, this.text, this.mandatory);
  final String type;
  final String text;
  final bool mandatory;
}

final class TradeOpportunity {
  const TradeOpportunity({
    required this.tradeOpportunityId,
    required this.title,
    required this.description,
    required this.sourceType,
    required this.visibility,
    required this.status,
    this.externalPartyName,
    this.validUntil,
    this.requirements = const [],
  });

  factory TradeOpportunity.fromJson(Map<String, dynamic> row) => TradeOpportunity(
    tradeOpportunityId: _string(row, 'tradeOpportunityId'),
    title: _string(row, 'title'),
    description: _optional(row, 'description') ?? '',
    sourceType: _string(row, 'sourceType'),
    visibility: _string(row, 'visibility'),
    status: _string(row, 'status'),
    externalPartyName: _optional(row, 'externalPartyName'),
    validUntil: _date(row, 'validUntil'),
    requirements: [
      for (final item in _list(row['requirements'] ?? const []))
        Requirement(
          _optional(item, 'requirementType') ?? 'OTHER',
          _optional(item, 'requirementText') ?? '',
          item['isMandatory'] == true,
        ),
    ],
  );

  final String tradeOpportunityId;
  final String title;
  final String description;
  final String sourceType;
  final String visibility;
  final String status;
  final String? externalPartyName;
  final DateTime? validUntil;
  final List<Requirement> requirements;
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
    this.reason,
    this.occurredAt,
  });

  factory ConnectionHistoryEntry.fromJson(Map<String, dynamic> row) => ConnectionHistoryEntry(
    id: _string(row, 'connectionHistoryId'),
    toStatus: _string(row, 'toStatus'),
    fromStatus: _optional(row, 'fromStatus'),
    changedByAccountId: _optional(row, 'changedByAccountId'),
    reason: _optional(row, 'reason'),
    occurredAt: _date(row, 'occurredAt'),
  );

  final String id;
  final String toStatus;
  final String? fromStatus;
  final String? changedByAccountId;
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
  const MeetingParticipant(this.companyId, this.accountId, this.responseStatus);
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
