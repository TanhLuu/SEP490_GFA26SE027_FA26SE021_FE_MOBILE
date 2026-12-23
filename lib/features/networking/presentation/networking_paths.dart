const networkingPath = '/networking';
const networkingCompaniesPath = '/networking/companies';
const networkingNeedsPath = '/networking/needs';
const networkingRecommendationsPath = '/networking/recommendations';
const networkingAssistantPath = '/networking/ai-assistant';
const networkingRecommendedPostsPath = '/networking/recommended-posts';
const networkingMyPostsPath = '/networking/my-posts';
const networkingConnectionsPath = '/networking/connections';
const networkingConnectionHistoryPath = '/networking/connections/history';
const networkingMeetingsPath = '/networking/meetings';
const networkingCardsPath = '/networking/cards';
const networkingIntroductionsPath = '/networking/introductions';
String networkingCompanyPath(String id, {String? tenantId}) =>
    _scopedPath('$networkingCompaniesPath/${Uri.encodeComponent(id)}', tenantId);
String networkingNeedPath(String id, {String? tenantId}) =>
    _scopedPath('$networkingNeedsPath/${Uri.encodeComponent(id)}', tenantId);
String networkingConnectionPath(String id) =>
    '$networkingConnectionsPath/${Uri.encodeComponent(id)}';
String networkingMeetingPath(String id) => '$networkingMeetingsPath/${Uri.encodeComponent(id)}';

bool isNetworkingLocation(String location) =>
    location == networkingPath || location.startsWith('$networkingPath/');

String _scopedPath(String path, String? tenantId) =>
    tenantId == null ? path : Uri(path: path, queryParameters: {'tenantId': tenantId}).toString();
