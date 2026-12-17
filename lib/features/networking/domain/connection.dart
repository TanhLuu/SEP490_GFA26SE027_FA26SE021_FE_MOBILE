import 'company_connection.dart';
import 'networking_models_helpers.dart';

final class Connection implements ConnectionVersion {
  const Connection({
    required this.connectionId,
    required this.companyAId,
    required this.companyBId,
    required this.requestedByCompanyId,
    required this.status,
    required this.version,
    this.retryAt,
    this.upcomingMeetingCount = 0,
    this.requestedAt,
    this.connectedAt,
    this.closedAt,
    this.blockedByCompanyId,
    this.companyAName,
    this.companyBName,
    this.partnerIndustries = const [],
    this.sharedTenantIds,
    this.tenantIds = const [],
    this.requestMessage,
    this.lastMessageAt,
  });

  factory Connection.fromJson(Map<String, dynamic> row) => Connection(
    connectionId: networkingString(row, 'connectionId'),
    companyAId: networkingString(row, 'companyAId'),
    companyBId: networkingString(row, 'companyBId'),
    requestedByCompanyId: networkingString(row, 'requestedByCompanyId'),
    status: networkingString(row, 'status'),
    version: networkingInt(row, 'version'),
    retryAt: networkingDate(row, 'retryAt'),
    upcomingMeetingCount: (row['upcomingMeetingCount'] as num?)?.toInt() ?? 0,
    requestedAt: networkingDate(row, 'requestedAt'),
    connectedAt: networkingDate(row, 'connectedAt'),
    closedAt: networkingDate(row, 'closedAt'),
    blockedByCompanyId: networkingOptional(row, 'blockedByCompanyId'),
    companyAName: networkingOptional(row, 'companyAName'),
    companyBName: networkingOptional(row, 'companyBName'),
    partnerIndustries: [
      for (final i in networkingList(row['partnerIndustries'] ?? const []))
        networkingOptional(i, 'industryName') ?? '',
    ].where((s) => s.isNotEmpty).toList(),
    sharedTenantIds: (row['sharedTenantIds'] as List?)?.cast<String>(),
    tenantIds: (row['tenantIds'] as List? ?? const []).cast<String>(),
    requestMessage: networkingOptional(row, 'requestMessage'),
    lastMessageAt: networkingDate(row, 'lastMessageAt'),
  );

  @override
  final String connectionId;
  final String companyAId;
  final String companyBId;
  final String requestedByCompanyId;
  final String status;
  @override
  final int version;
  final DateTime? retryAt;
  final int upcomingMeetingCount;
  final DateTime? requestedAt;
  final DateTime? connectedAt;
  final DateTime? closedAt;
  final String? blockedByCompanyId;
  final String? companyAName;
  final String? companyBName;
  final List<String> partnerIndustries;
  final List<String> tenantIds;
  final List<String>? sharedTenantIds;
  final String? requestMessage;
  final DateTime? lastMessageAt;
  bool get coolingDown => retryAt?.isAfter(DateTime.now()) == true;
  String get cancellationWarning =>
      upcomingMeetingCount > 0 ? ' $upcomingMeetingCount lịch hẹn chưa bắt đầu sẽ bị hủy.' : '';
  String? counterpartName(String own) =>
      networkingSame(companyAId, own) ? companyBName : companyAName;

  /// The other company of the connection, seen from [own].
  String counterpartOf(String own) => networkingSame(companyAId, own) ? companyBId : companyAId;

  /// Only the recipient of a PENDING request may accept or decline it.
  bool incomingFor(String own) => !networkingSame(requestedByCompanyId, own);
}
