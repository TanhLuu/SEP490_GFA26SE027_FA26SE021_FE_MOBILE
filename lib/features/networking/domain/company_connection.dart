import 'networking_models_helpers.dart';

final class CompanyConnection {
  const CompanyConnection({
    required this.connectionId,
    required this.status,
    required this.isIncoming,
  });
  factory CompanyConnection.fromJson(Map<String, dynamic> row) => CompanyConnection(
    connectionId: networkingString(row, 'connectionId'),
    status: networkingString(row, 'status'),
    isIncoming: row['isIncoming'] == true,
  );
  final String connectionId;
  final String status;
  final bool isIncoming;
}
