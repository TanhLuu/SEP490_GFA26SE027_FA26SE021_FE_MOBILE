import 'networking_models_helpers.dart';
import 'company_connection.dart';

final class CompanyProfile {
  const CompanyProfile({
    required this.companyId,
    required this.displayName,
    this.description,
    this.industries = const [],
    this.connection,
    this.sharedTenantIds,
  });

  factory CompanyProfile.fromJson(Map<String, dynamic> row) => CompanyProfile(
    companyId: networkingString(row, 'companyId'),
    displayName: networkingString(row, 'displayName'),
    description: networkingOptional(row, 'description'),
    sharedTenantIds: (row['sharedTenantIds'] as List?)?.cast<String>(),
    connection: row['connection'] is Map
        ? CompanyConnection.fromJson(networkingMap(row['connection']))
        : null,
    industries: [
      for (final item in networkingList(row['industries'] ?? const []))
        networkingOptional(item, 'industryName') ?? '',
    ].where((name) => name.isNotEmpty).toList(),
  );

  final String companyId;
  final String displayName;
  final String? description;
  final List<String> industries;
  final CompanyConnection? connection;
  final List<String>? sharedTenantIds;
}
