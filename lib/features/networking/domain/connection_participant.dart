import 'networking_models_helpers.dart';

final class ConnectionParticipant {
  const ConnectionParticipant(this.companyId, this.accountId, this.displayName);
  factory ConnectionParticipant.fromJson(Map<String, dynamic> row) => ConnectionParticipant(
    networkingString(row, 'companyId'),
    networkingString(row, 'accountId'),
    networkingString(row, 'displayName'),
  );
  final String companyId;
  final String accountId;
  final String displayName;
}
