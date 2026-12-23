import 'package:go_router/go_router.dart';

import 'package:bizconnect_mobile/features/event/event_api.dart';
import 'pages/community_pages.dart';
import 'pages/notice_pages.dart';
import 'widgets/community_space_back.dart';

const communityPath = '/community';
const communityNewsPath = '/community/news';
const communityNoticesPath = '/community/notices';
const communitySurveysPath = '/community/surveys';
const communityVotingPath = '/community/voting';
const communityEventsPath = '/community/events';
String communityArticlePath(String id) => '$communityNewsPath/${Uri.encodeComponent(id)}';
String communityNoticePath(String id) => '$communityNoticesPath/${Uri.encodeComponent(id)}';
String communitySurveyPath(String id) => '$communitySurveysPath/${Uri.encodeComponent(id)}';
String communityBallotPath(String id) => '$communityVotingPath/${Uri.encodeComponent(id)}';
String communityEventPath(String id) => '$communityEventsPath/${Uri.encodeComponent(id)}';

bool isCommunityLocation(String location) =>
    location == communityPath || location.startsWith('$communityPath/');

/// Community & Event participation for the BUSINESS_OWNER. One association scope (from the
/// Company's IAM-confirmed memberships) is shared by every page below.
List<RouteBase> communityRoutes() => [
  GoRoute(
    path: communityPath,
    builder: (_, _) => const CommunitySpaceBack(child: CommunityHomePage()),
  ),
  GoRoute(
    path: communityNewsPath,
    builder: (_, _) => const CommunitySpaceBack(child: NewsListPage()),
  ),
  GoRoute(
    path: '$communityNewsPath/:id',
    builder: (_, s) => NewsDetailPage(
      articleId: s.pathParameters['id']!,
      tenantId: s.uri.queryParameters['tenantId'],
    ),
  ),
  GoRoute(
    path: communityNoticesPath,
    builder: (_, _) => const CommunitySpaceBack(child: NoticeListPage()),
  ),
  GoRoute(
    path: '$communityNoticesPath/:id',
    builder: (_, s) => NoticeDetailPage(
      noticeId: s.pathParameters['id']!,
      tenantId: s.uri.queryParameters['tenantId'],
    ),
  ),
  GoRoute(
    path: communitySurveysPath,
    builder: (_, _) => const CommunitySpaceBack(child: SurveyListPage()),
  ),
  GoRoute(
    path: '$communitySurveysPath/:id',
    builder: (_, s) => SurveyResponsePage(
      surveyId: s.pathParameters['id']!,
      tenantId: s.uri.queryParameters['tenantId'],
    ),
  ),
  GoRoute(
    path: communityVotingPath,
    builder: (_, _) => const CommunitySpaceBack(child: VotingListPage()),
  ),
  GoRoute(
    path: '$communityVotingPath/:id',
    builder: (_, state) => BallotPage(
      sessionId: state.pathParameters['id']!,
      tenantId: state.uri.queryParameters['tenantId'],
    ),
  ),
  GoRoute(
    path: communityEventsPath,
    builder: (_, _) => const CommunitySpaceBack(child: EventListPage()),
  ),
  GoRoute(
    path: '$communityEventsPath/:id',
    builder: (_, state) => EventDetailPage(
      eventId: state.pathParameters['id']!,
      tenantId: state.uri.queryParameters['tenantId'],
    ),
  ),
];
