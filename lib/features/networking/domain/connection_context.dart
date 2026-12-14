import 'networking_models_helpers.dart';

final class ConnectionContext {
  const ConnectionContext(this.sourceType, this.sourceRefId, this.createdAt, {this.tenantId});
  factory ConnectionContext.fromJson(Map<String, dynamic> row) => ConnectionContext(
    networkingString(row, 'sourceType'),
    networkingOptional(row, 'sourceRefId'),
    networkingDate(row, 'createdAt'),
    tenantId: networkingOptional(row, 'tenantId'),
  );
  final String? tenantId;
  final String sourceType;
  final String? sourceRefId;
  final DateTime? createdAt;
}
