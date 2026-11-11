import 'dart:typed_data';
import 'trade_details.dart';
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
    this.relatedPost,
    this.conditions = const [],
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
      relatedPost: row['relatedPost'] is Map
          ? RelatedPost.fromJson(_map(row['relatedPost']))
          : null,
      conditions: [
        for (final item in row['conditions'] is List ? row['conditions'] as List : const [])
          if (item is Map) TradeCondition.fromJson(_map(item)),
      ],
    );
  }

  final CompanyProfile company;
  final int rank;
  final double score;
  final RelatedPost? relatedPost;
  final String scoreKind;

  /// Trade terms compared with [relatedPost]; kept apart from [score].
  final List<TradeCondition> conditions;

  /// Suggested for the need and not yet seen by the owner (stored need lists only).
  final bool isNew;
  final DateTime? firstRecommendedAt;
}

/// One trade term (PRICE, QUANTITY, MIN_ORDER, TIME) compared with the partner's related post,
/// judged for the post owner: MET, NOT_MET or UNKNOWN (missing or incomparable data), with a
/// Vietnamese explanation.
final class TradeCondition {
  const TradeCondition(this.code, this.status, this.detail);
  factory TradeCondition.fromJson(Map<String, dynamic> row) => TradeCondition(
    '${row['code'] ?? ''}',
    '${row['status'] ?? ''}',
    row['detail'] is String ? row['detail'] as String : '',
  );
  final String code, status, detail;
}

final class RelatedPost {
  const RelatedPost(this.id, this.title, {this.specification});
  factory RelatedPost.fromJson(Map<String, dynamic> row) => RelatedPost(
    _string(row, 'businessNeedId'),
    _string(row, 'title'),
    specification: _optional(row, 'specification'),
  );
  final String id, title;

  /// The partner's own product specification; shown, never compared.
  final String? specification;
}

/// One partner's share of a supply plan; quantities and [unitPrice] are in the owner's unit.
final class SupplyPlanPart {
  const SupplyPlanPart({
    required this.companyId,
    required this.displayName,
    required this.postTitle,
    required this.partnerQuantityText,
    required this.allocatedQuantity,
    required this.sharePercent,
    required this.timeStatus,
    this.specification,
    this.location,
    this.minOrderQuantity,
    this.unitPrice,
    this.partAmount,
  });
  factory SupplyPlanPart.fromJson(Map<String, dynamic> row) => SupplyPlanPart(
    companyId: _string(row, 'companyId'),
    displayName: _string(row, 'displayName'),
    postTitle: _optional(row, 'postTitle') ?? '',
    partnerQuantityText: _optional(row, 'partnerQuantityText') ?? '',
    allocatedQuantity: (row['allocatedQuantity'] as num?) ?? 0,
    sharePercent: (row['sharePercent'] as num?)?.toInt() ?? 0,
    timeStatus: _optional(row, 'timeStatus') ?? 'UNKNOWN',
    specification: _optional(row, 'specification'),
    location: _optional(row, 'location'),
    minOrderQuantity: row['minOrderQuantity'] as num?,
    unitPrice: row['unitPrice'] as num?,
    partAmount: row['partAmount'] as num?,
  );
  final String companyId, displayName, postTitle, partnerQuantityText, timeStatus;
  final String? specification, location;
  final num allocatedQuantity;
  final int sharePercent;
  final num? minOrderQuantity, unitPrice, partAmount;
}

/// Advisory plan over the most relevant suggestions: combine suppliers for a BUY post
/// (BUYER_SOURCING) or spread a SELL offer over buyers (SELLER_DISTRIBUTION). Nothing is ordered,
/// reserved or sent; [notes] are complete Vietnamese sentences.
final class SupplyPlan {
  const SupplyPlan({
    required this.mode,
    required this.status,
    required this.allocatedQuantity,
    required this.coveragePercent,
    required this.sufficientPartnerCount,
    required this.parts,
    required this.notes,
    this.reason,
    this.targetQuantity,
    this.unitName,
    this.estimatedAmount,
    this.budget,
    this.amountStatus,
  });
  static SupplyPlan? fromJson(Object? json) {
    if (json is! Map) return null;
    final row = _map(json);
    return SupplyPlan(
      mode: _optional(row, 'mode') ?? 'BUYER_SOURCING',
      status: _optional(row, 'status') ?? 'NOT_APPLICABLE',
      reason: _optional(row, 'reason'),
      targetQuantity: row['targetQuantity'] as num?,
      unitName: _optional(row, 'unitName'),
      allocatedQuantity: (row['allocatedQuantity'] as num?) ?? 0,
      coveragePercent: (row['coveragePercent'] as num?)?.toInt() ?? 0,
      sufficientPartnerCount: (row['sufficientPartnerCount'] as num?)?.toInt() ?? 0,
      parts: [
        for (final item in row['parts'] is List ? row['parts'] as List : const [])
          if (item is Map) SupplyPlanPart.fromJson(_map(item)),
      ],
      estimatedAmount: row['estimatedAmount'] as num?,
      budget: row['budget'] as num?,
      amountStatus: _optional(row, 'amountStatus'),
      notes: [
        for (final note in row['notes'] is List ? row['notes'] as List : const [])
          if (note is String) note,
      ],
    );
  }

  final String mode, status;
  final String? reason, unitName, amountStatus;
  final num? targetQuantity, estimatedAmount, budget;
  final num allocatedQuantity;
  final int coveragePercent, sufficientPartnerCount;
  final List<SupplyPlanPart> parts;
  final List<String> notes;
  bool get buying => mode == 'BUYER_SOURCING';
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
    this.supplyPlan,
  });

  factory StoredRecommendations.fromJson(Object? json) {
    final row = _map(json);
    return StoredRecommendations(
      pending: _string(row, 'status') == 'PENDING',
      refreshing: row['refreshing'] == true,
      generatedAt: _date(row, 'generatedAt'),
      lastErrorCode: _optional(row, 'lastErrorCode'),
      items: recommendationsFromJson(row),
      supplyPlan: SupplyPlan.fromJson(row['supplyPlan']),
    );
  }

  final bool pending;
  final bool refreshing;
  final DateTime? generatedAt;
  final String? lastErrorCode;
  final List<RecommendedCompany> items;

  /// Null while pending; recomputed by the Backend on the next read.
  final SupplyPlan? supplyPlan;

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

final class CompanyConnection {
  const CompanyConnection({
    required this.connectionId,
    required this.status,
    required this.isIncoming,
  });
  factory CompanyConnection.fromJson(Map<String, dynamic> row) => CompanyConnection(
    connectionId: _string(row, 'connectionId'),
    status: _string(row, 'status'),
    isIncoming: row['isIncoming'] == true,
  );
  final String connectionId;
  final String status;
  final bool isIncoming;
}

final class CompanyProfile {
  const CompanyProfile({
    required this.companyId,
    required this.displayName,
    this.description,
    this.industries = const [],
    this.connection,
  });

  factory CompanyProfile.fromJson(Map<String, dynamic> row) => CompanyProfile(
    companyId: _string(row, 'companyId'),
    displayName: _string(row, 'displayName'),
    description: _optional(row, 'description'),
    connection: row['connection'] is Map
        ? CompanyConnection.fromJson(_map(row['connection']))
        : null,
    industries: [
      for (final item in _list(row['industries'] ?? const []))
        _optional(item, 'industryName') ?? '',
    ].where((name) => name.isNotEmpty).toList(),
  );

  final String companyId;
  final String displayName;
  final String? description;
  final List<String> industries;
  final CompanyConnection? connection;
}

final class ProductCategoryNode {
  const ProductCategoryNode({
    required this.id,
    required this.code,
    required this.name,
    this.children = const [],
  });
  factory ProductCategoryNode.fromJson(Map<String, dynamic> row) => ProductCategoryNode(
    id: _string(row, 'productCategoryId'),
    code: _string(row, 'code'),
    name: _string(row, 'name'),
    children: [
      for (final child in _list(row['children'] ?? const [])) ProductCategoryNode.fromJson(child),
    ],
  );
  final String id, code, name;
  final List<ProductCategoryNode> children;
}

final class ProductCategorySummary {
  const ProductCategorySummary({
    required this.id,
    required this.code,
    required this.name,
    this.parentName,
  });
  factory ProductCategorySummary.fromJson(Map<String, dynamic> row) => ProductCategorySummary(
    id: _string(row, 'id'),
    code: _string(row, 'code'),
    name: _string(row, 'name'),
    parentName: _optional(row, 'parentName'),
  );
  final String id, code, name;
  final String? parentName;
  String get label => parentName == null ? name : '$parentName › $name';
}

final class BusinessNeed {
  const BusinessNeed({
    required this.businessNeedId,
    required this.companyId,
    required this.title,
    required this.description,
    required this.needType,
    required this.status,
    this.expiresAt,
    this.trade = const TradeDetails(),
    this.unitName,
    this.packContentUnitName,
    this.version = 0,
    this.associationScopeTenantIds = const [],
    this.productCategory,
  });

  factory BusinessNeed.fromJson(Map<String, dynamic> row) => BusinessNeed(
    productCategory: row['productCategory'] is Map
        ? ProductCategorySummary.fromJson(_map(row['productCategory']))
        : null,
    expiresAt: _date(row, 'expiresAt'),
    trade: row['trade'] is Map ? TradeDetails.fromJson(_map(row['trade'])) : const TradeDetails(),
    unitName: _optional(row, 'unitName'),
    packContentUnitName: _optional(row, 'packContentUnitName'),
    businessNeedId: _string(row, 'businessNeedId'),
    companyId: _string(row, 'companyId'),
    title: _string(row, 'title'),
    description: _optional(row, 'description') ?? '',
    needType: _string(row, 'needType'),
    status: _string(row, 'status'),
    version: (row['version'] as num?)?.toInt() ?? 0,
    associationScopeTenantIds: (row['associationScopeTenantIds'] as List? ?? const [])
        .cast<String>(),
  );

  final DateTime? expiresAt;
  String get displayStatus =>
      (status == 'ACTIVE' || status == 'PAUSED') &&
          expiresAt != null &&
          !expiresAt!.isAfter(DateTime.now())
      ? 'CLOSED'
      : status;
  final TradeDetails trade;
  final String? unitName, packContentUnitName;
  final String businessNeedId;
  final String companyId;
  final String title;
  final String description;
  final String needType;
  final String status;
  final int version;
  final List<String> associationScopeTenantIds;
  final ProductCategorySummary? productCategory;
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
    this.blockedByCompanyId,
    this.companyAName,
    this.companyBName,
    this.partnerIndustries = const [],
    this.tenantIds = const [],
    this.requestMessage,
    this.lastMessageAt,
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
    blockedByCompanyId: _optional(row, 'blockedByCompanyId'),
    companyAName: _optional(row, 'companyAName'),
    companyBName: _optional(row, 'companyBName'),
    partnerIndustries: [
      for (final i in _list(row['partnerIndustries'] ?? const []))
        _optional(i, 'industryName') ?? '',
    ].where((s) => s.isNotEmpty).toList(),
    tenantIds: (row['tenantIds'] as List? ?? const []).cast<String>(),
    requestMessage: _optional(row, 'requestMessage'),
    lastMessageAt: _date(row, 'lastMessageAt'),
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
  final String? blockedByCompanyId;
  final String? companyAName;
  final String? companyBName;
  final List<String> partnerIndustries;
  final List<String> tenantIds;
  final String? requestMessage;
  final DateTime? lastMessageAt;
  String? counterpartName(String own) => _same(companyAId, own) ? companyBName : companyAName;

  /// The other company of the connection, seen from [own].
  String counterpartOf(String own) => _same(companyAId, own) ? companyBId : companyAId;

  /// Only the recipient of a PENDING request may accept or decline it.
  bool incomingFor(String own) => !_same(requestedByCompanyId, own);
}

final class ConnectionDetail {
  const ConnectionDetail(this.connection, {this.contexts = const []});
  final Connection connection;
  final List<ConnectionContext> contexts;
}

final class ConnectionContext {
  const ConnectionContext(this.sourceType, this.sourceRefId, this.createdAt);
  factory ConnectionContext.fromJson(Map<String, dynamic> row) => ConnectionContext(
    _string(row, 'sourceType'),
    _optional(row, 'sourceRefId'),
    _date(row, 'createdAt'),
  );
  final String sourceType;
  final String? sourceRefId;
  final DateTime? createdAt;
}

// ── Private conversation ────────────────────────────────────────────────────────────────

final class Conversation {
  const Conversation(this.conversationId, this.status);
  factory Conversation.fromJson(Map<String, dynamic> row) =>
      Conversation(_string(row, 'conversationId'), _optional(row, 'status') ?? 'ACTIVE');
  final String conversationId;
  final String status;
}

final class ChatDraftFile {
  const ChatDraftFile(this.name, this.bytes);
  final String name;
  final Uint8List bytes;
  bool get image => RegExp(r'\.(png|jpe?g|webp)$', caseSensitive: false).hasMatch(name);
}

abstract final class ChatFilePolicy {
  static const imageExtensions = ['png', 'jpg', 'jpeg', 'webp'];
  static const documentExtensions = ['doc', 'docx', 'pdf'];
  static String? validate(String name, int size) {
    if (!RegExp(r'\.(png|jpe?g|webp|docx?|pdf)$', caseSensitive: false).hasMatch(name)) {
      return 'Chỉ gửi ảnh PNG/JPEG/WebP, Word (.doc/.docx) hoặc PDF.';
    }
    if (size == 0) return 'Không thể gửi tệp rỗng.';
    if (size > 10 * 1024 * 1024) return 'Mỗi tệp tối đa 10 MB.';
    return null;
  }
}

final class ChatAttachment {
  const ChatAttachment({
    required this.id,
    required this.fileName,
    required this.contentType,
    required this.size,
  });
  factory ChatAttachment.fromJson(Map<String, dynamic> row) => ChatAttachment(
    id: _string(row, 'messageAttachmentId'),
    fileName: _string(row, 'fileName'),
    contentType: _string(row, 'contentType'),
    size: (row['fileSizeBytes'] as num?)?.toInt() ?? 0,
  );
  final String id;
  final String fileName;
  final String contentType;
  final int size;
  bool get image => contentType.startsWith('image/');
}

final class ChatMessage {
  const ChatMessage({
    required this.messageId,
    required this.senderAccountId,
    this.senderName,
    required this.senderCompanyId,
    required this.content,
    this.attachments = const [],
    this.sentAt,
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
      attachments: row['attachments'] is List
          ? [for (final file in row['attachments'] as List) ChatAttachment.fromJson(_map(file))]
          : const [],
      sentAt: _date(row, 'sentAt'),
      readAt: receipt is Map ? _date(_map(receipt), 'readAt') : null,
    );
  }

  final String messageId;
  final String senderAccountId;
  final String? senderName;
  final String senderCompanyId;
  final String content;
  final List<ChatAttachment> attachments;
  final DateTime? sentAt;

  /// The signed-in account's own read receipt (the partner's read state is not disclosed).
  final DateTime? readAt;

  bool sentBy(String companyId) => _same(senderCompanyId, companyId);
}

/// Counterparty representatives the Backend has already disclosed to this participant: who sent
/// the pending request (when they requested) or accepted it (when we requested), and senders of
/// their messages. There is no representative directory API.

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

// ── Business cards (distinct from the event check-in QR) ───────────────────────────────

/// Company profile and a deterministic routing payload; no issued token is persisted.
final class PersonalBusinessCardData {
  const PersonalBusinessCardData(this.details, this.qrData);
  factory PersonalBusinessCardData.fromJson(Object? value) {
    final row = _map(value);
    return PersonalBusinessCardData(CardPreview.fromJson(row['details']), _string(row, 'qrData'));
  }
  final CardPreview details;
  final String qrData;
}

final class CardPreview {
  const CardPreview({
    required this.companyId,
    required this.companyDisplayName,
    this.representativeName,
    this.legalName,
    this.taxId,
    this.description,
    this.email,
    this.phone,
    this.address,
    this.foundedDate,
    this.verified = false,
    this.industries = const [],
  });
  factory CardPreview.fromJson(Object? value) {
    final row = _map(value);
    return CardPreview(
      companyId: _string(row, 'companyId'),
      companyDisplayName: _string(row, 'companyDisplayName'),
      representativeName: _optional(row, 'representativeName'),
      legalName: _optional(row, 'legalName'),
      taxId: _optional(row, 'taxId'),
      description: _optional(row, 'description'),
      email: _optional(row, 'email'),
      phone: _optional(row, 'phone'),
      address: _optional(row, 'address'),
      foundedDate: _optional(row, 'foundedDate'),
      verified: row['verified'] == true,
      industries: (row['industries'] as List? ?? const [])
          .map((item) => _string(_map(item), 'name'))
          .toList(),
    );
  }
  final String companyId, companyDisplayName;
  final String? representativeName,
      legalName,
      taxId,
      description,
      email,
      phone,
      address,
      foundedDate;
  final bool verified;
  final List<String> industries;
}

class RecommendedPost {
  const RecommendedPost({
    required this.businessNeedId,
    required this.companyName,
    required this.title,
    required this.description,
    required this.needType,
    this.productCategory,
  });
  final String businessNeedId, companyName, title, description, needType;
  final ProductCategorySummary? productCategory;
  factory RecommendedPost.fromJson(Map<String, dynamic> row) => RecommendedPost(
    productCategory: row['productCategory'] is Map
        ? ProductCategorySummary.fromJson(_map(row['productCategory']))
        : null,
    businessNeedId: _string(row, 'businessNeedId'),
    companyName: _string(row, 'companyName'),
    title: _string(row, 'title'),
    description: _string(row, 'description'),
    needType: _string(row, 'needType'),
  );
}

final class ConnectionParticipant {
  const ConnectionParticipant(this.companyId, this.accountId, this.displayName);
  factory ConnectionParticipant.fromJson(Map<String, dynamic> row) => ConnectionParticipant(
    _string(row, 'companyId'),
    _string(row, 'accountId'),
    _string(row, 'displayName'),
  );
  final String companyId;
  final String accountId;
  final String displayName;
}
