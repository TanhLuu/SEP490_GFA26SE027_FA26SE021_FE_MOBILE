import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The IAM-resolved Company of this session (company-access) and the signed-in account, provided
/// once at the networking route scope. Never typed in or taken from a URL.
final class NetworkingIdentity {
  const NetworkingIdentity({required this.companyId, this.accountId});
  final String companyId;

  /// Used only to find the account's own meeting participation.
  final String? accountId;
}

String ownCompanyId(BuildContext context) => context.read<NetworkingIdentity>().companyId;
String? ownAccountId(BuildContext context) => context.read<NetworkingIdentity>().accountId;
