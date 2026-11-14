import 'networking_models_helpers.dart';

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
    connectionId: networkingString(row, 'connectionId'),
    companyAId: networkingString(row, 'companyAId'),
    companyBId: networkingString(row, 'companyBId'),
    requestedByCompanyId: networkingString(row, 'requestedByCompanyId'),
    status: networkingString(row, 'status'),
    version: networkingInt(row, 'version'),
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
    tenantIds: (row['tenantIds'] as List? ?? const []).cast<String>(),
    requestMessage: networkingOptional(row, 'requestMessage'),
    lastMessageAt: networkingDate(row, 'lastMessageAt'),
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
  String? counterpartName(String own) =>
      networkingSame(companyAId, own) ? companyBName : companyAName;

  /// The other company of the connection, seen from [own].
  String counterpartOf(String own) => networkingSame(companyAId, own) ? companyBId : companyAId;

  /// Only the recipient of a PENDING request may accept or decline it.
  bool incomingFor(String own) => !networkingSame(requestedByCompanyId, own);
}
