import 'package:go_router/go_router.dart';

import 'networking_paths.dart';
import 'package:bizconnect_mobile/features/ai_assistant/ai_assistant_api.dart';
import 'pages/card_pages.dart';
import 'pages/connection_pages.dart';
import 'pages/discovery_pages.dart';
import 'pages/post_pages.dart';
import 'pages/meeting_pages.dart';
import 'pages/activity_pages.dart';

export 'networking_paths.dart';

/// B2B networking for the BUSINESS_OWNER. Tenant-scoped discovery uses the association selected
/// among the Company's own memberships; company-scoped calls use the IAM-resolved Company.
List<RouteBase> networkingRoutes() => [
  GoRoute(path: '/networking/ai-assistant', builder: (_, _) => const AssistantPage()),
  GoRoute(path: networkingPath, builder: (_, _) => const NetworkingHomePage()),
  GoRoute(path: networkingCompaniesPath, builder: (_, _) => const CompanyDirectoryPage()),
  GoRoute(
    path: '$networkingCompaniesPath/:id',
    builder: (_, s) => CompanyProfilePage(
      tenantId: s.uri.queryParameters['tenantId'],
      companyId: s.pathParameters['id']!,
    ),
  ),
  GoRoute(
    path: networkingNeedsPath,
    builder: (_, s) => NeedListPage(
      search: s.uri.queryParameters['search'] == '1',
      needType: s.uri.queryParameters['type'] ?? '',
    ),
  ),
  GoRoute(path: networkingRecommendationsPath, builder: (_, _) => const SuggestionsPage()),
  GoRoute(
    path: '$networkingNeedsPath/:id',
    builder: (_, s) => NeedDetailPage(
      tenantId: s.uri.queryParameters['tenantId'],
      needId: s.pathParameters['id']!,
    ),
  ),
  GoRoute(
    path: networkingRecommendedPostsPath,
    builder: (_, _) => const SuggestionsPage(posts: true),
  ),
  GoRoute(path: networkingMyPostsPath, builder: (_, _) => const OwnPostsPage()),
  GoRoute(
    path: '$networkingMyPostsPath/new',
    builder: (_, s) => PostEditorPage(copyFrom: s.uri.queryParameters['copyFrom']),
  ),
  GoRoute(
    path: '$networkingMyPostsPath/:id',
    builder: (_, s) => PostEditorPage(postId: s.pathParameters['id']!),
  ),
  GoRoute(path: networkingConnectionsPath, builder: (_, _) => const ConnectionListPage()),
  GoRoute(path: networkingConnectionHistoryPath, redirect: (_, _) => networkingConnectionsPath),
  GoRoute(
    path: '$networkingConnectionsPath/:id',
    builder: (_, s) => ConnectionDetailPage(
      connectionId: s.pathParameters['id']!,
      openMeeting: s.uri.queryParameters['tab'] == 'meetings',
      postTitle: s.extra is String ? s.extra as String : null,
    ),
  ),
  GoRoute(path: networkingMeetingsPath, builder: (_, _) => const MeetingListPage()),
  GoRoute(
    path: '$networkingMeetingsPath/:id',
    builder: (_, s) => MeetingDetailPage(meetingId: s.pathParameters['id']!),
  ),
  GoRoute(
    path: networkingCardsPath,
    builder: (_, s) => BusinessCardsPage(scan: s.uri.queryParameters['scan'] == '1'),
  ),
  GoRoute(path: networkingIntroductionsPath, builder: (_, _) => const IntroductionsPage()),
];
