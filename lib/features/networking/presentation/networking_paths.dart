const networkingPath = '/networking';
const networkingCompaniesPath = '/networking/companies';
const networkingNeedsPath = '/networking/needs';
const networkingRecommendationsPath = '/networking/recommendations';
const networkingRecommendedPostsPath = '/networking/recommended-posts';
const networkingMyPostsPath = '/networking/my-posts';
const networkingConnectionsPath = '/networking/connections';
const networkingConnectionHistoryPath = '/networking/connections/history';
const networkingMeetingsPath = '/networking/meetings';
const networkingCardsPath = '/networking/cards';
const networkingIntroductionsPath = '/networking/introductions';
String networkingCompanyPath(String id) => '$networkingCompaniesPath/${Uri.encodeComponent(id)}';
String networkingNeedPath(String id) => '$networkingNeedsPath/${Uri.encodeComponent(id)}';
String networkingConnectionPath(String id) =>
    '$networkingConnectionsPath/${Uri.encodeComponent(id)}';
String networkingMeetingPath(String id) => '$networkingMeetingsPath/${Uri.encodeComponent(id)}';

bool isNetworkingLocation(String location) =>
    location == networkingPath || location.startsWith('$networkingPath/');
