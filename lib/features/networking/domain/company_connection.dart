import 'networking_models_helpers.dart';

abstract interface class ConnectionVersion {
  String get connectionId;
  int get version;
}

final class CompanyConnection implements ConnectionVersion {
  const CompanyConnection({
    required this.connectionId,
    required this.status,
    required this.isIncoming,
    this.version = 0,
    this.retryAt,
  });
  factory CompanyConnection.fromJson(Map<String, dynamic> row) => CompanyConnection(
    connectionId: networkingString(row, 'connectionId'),
    status: networkingString(row, 'status'),
    isIncoming: row['isIncoming'] == true,
    version: (row['version'] as num?)?.toInt() ?? 0,
    retryAt: networkingDate(row, 'retryAt'),
  );
  final DateTime? retryAt;
  @override
  final int version;
  bool get ended => const {'CANCELLED', 'DECLINED', 'CLOSED'}.contains(status);
  bool get coolingDown => ended && retryAt?.isAfter(DateTime.now()) == true;
  @override
  final String connectionId;
  final String status;
  final bool isIncoming;
}
