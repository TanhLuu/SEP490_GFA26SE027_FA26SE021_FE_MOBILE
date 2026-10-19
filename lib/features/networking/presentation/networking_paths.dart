import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

const networkingPath = '/networking';
const networkingCompaniesPath = '/networking/companies';
const networkingNeedsPath = '/networking/needs';
const networkingRecommendationsPath = '/networking/recommendations';
const networkingRecommendedPostsPath = '/networking/recommended-posts';
const networkingMyPostsPath = '/networking/my-posts';
const networkingSavedPostsPath = '/networking/saved-posts';
const networkingConnectionsPath = '/networking/connections';
const networkingConnectionHistoryPath = '/networking/connections/history';
const networkingMeetingsPath = '/networking/meetings';
const networkingCardsPath = '/networking/cards';
const networkingIntroductionsPath = '/networking/introductions';
const networkingHistoryPath = '/networking/history';
String networkingCompanyPath(String id) => '$networkingCompaniesPath/${Uri.encodeComponent(id)}';
String networkingNeedPath(String id) => '$networkingNeedsPath/${Uri.encodeComponent(id)}';
String networkingConnectionPath(String id) =>
    '$networkingConnectionsPath/${Uri.encodeComponent(id)}';
String networkingMeetingPath(String id) => '$networkingMeetingsPath/${Uri.encodeComponent(id)}';

bool isNetworkingLocation(String location) =>
    location == networkingPath || location.startsWith('$networkingPath/');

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
