import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/access_context.dart';
import '../../auth/presentation/bloc/auth_bloc.dart';
import '../../community/data/community_repository.dart';
import '../../community/presentation/bloc/community_cubits.dart';
import 'networking_paths.dart';
import '../../ai_assistant/presentation/assistant_page.dart';
import 'pages/card_pages.dart';
import 'pages/connection_pages.dart';
import 'pages/discovery_pages.dart';
import 'pages/post_pages.dart';
import 'pages/meeting_pages.dart';

export 'networking_paths.dart';

/// B2B networking for the BUSINESS_OWNER. Tenant-scoped discovery uses the association selected
/// among the Company's own memberships; company-scoped calls use the IAM-resolved Company.
List<RouteBase> networkingRoutes() => [
  ShellRoute(
    builder: (context, _, child) => _NetworkingScope(child: child),
    routes: [
      GoRoute(path: '/networking/ai-assistant', builder: (_, _) => const AssistantPage()),
      GoRoute(path: networkingPath, builder: (_, _) => const NetworkingHomePage()),
      GoRoute(path: networkingCompaniesPath, builder: (_, _) => const CompanyDirectoryPage()),
      GoRoute(
        path: '$networkingCompaniesPath/:id',
        builder: (_, s) => CompanyProfilePage(companyId: s.pathParameters['id']!),
      ),
      GoRoute(path: networkingNeedsPath, builder: (_, _) => const NeedListPage()),
      GoRoute(
        path: networkingRecommendationsPath,
        builder: (_, _) => const RecommendationsOverviewPage(),
      ),
      GoRoute(
        path: '$networkingNeedsPath/:id',
        builder: (_, s) => NeedDetailPage(needId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: networkingRecommendedPostsPath,
        builder: (_, _) => const RecommendedPostsPage(),
      ),
      GoRoute(path: networkingMyPostsPath, builder: (_, _) => const OwnPostsPage()),
      GoRoute(path: '$networkingMyPostsPath/new', builder: (_, _) => const PostEditorPage()),
      GoRoute(
        path: '$networkingMyPostsPath/:id',
        builder: (_, s) => PostEditorPage(postId: s.pathParameters['id']!),
      ),
      GoRoute(path: networkingSavedPostsPath, builder: (_, _) => const SavedPostsPage()),
      GoRoute(path: networkingConnectionsPath, builder: (_, _) => const ConnectionListPage()),
      GoRoute(
        path: '$networkingConnectionsPath/:id',
        builder: (_, s) => ConnectionDetailPage(connectionId: s.pathParameters['id']!),
      ),
      GoRoute(path: networkingMeetingsPath, builder: (_, _) => const MeetingListPage()),
      GoRoute(
        path: '$networkingMeetingsPath/:id',
        builder: (_, s) => MeetingDetailPage(meetingId: s.pathParameters['id']!),
      ),
      GoRoute(path: networkingCardsPath, builder: (_, _) => const BusinessCardsPage()),
    ],
  ),
];

class _NetworkingScope extends StatelessWidget {
  const _NetworkingScope({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // The redirect policy only admits networking routes for a resolved BUSINESS_OWNER @ COMPANY.
    final state = context.read<AuthBloc>().state;
    final access = state.access;
    final companyId = access is ResolvedAccess ? access.scopeId ?? '' : '';
    return RepositoryProvider.value(
      value: NetworkingIdentity(companyId: companyId, accountId: state.account?.id),
      child: BlocProvider(
        key: ValueKey(companyId),
        create: (_) => CommunityScopeCubit(context.read<CommunityRepository>(), companyId)..load(),
        child: child,
      ),
    );
  }
}
