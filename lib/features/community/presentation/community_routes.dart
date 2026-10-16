import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/access_context.dart';
import '../../auth/presentation/bloc/auth_bloc.dart';
import '../../event/presentation/pages/event_pages.dart';
import '../data/community_repository.dart';
import 'bloc/community_cubits.dart';
import 'pages/community_pages.dart';

const communityPath = '/community';
const communityNewsPath = '/community/news';
const communitySurveysPath = '/community/surveys';
const communityVotingPath = '/community/voting';
const communityEventsPath = '/community/events';
String communityArticlePath(String id) => '$communityNewsPath/${Uri.encodeComponent(id)}';
String communitySurveyPath(String id) => '$communitySurveysPath/${Uri.encodeComponent(id)}';
String communityBallotPath(String id) => '$communityVotingPath/${Uri.encodeComponent(id)}';
String communityEventPath(String id) => '$communityEventsPath/${Uri.encodeComponent(id)}';

bool isCommunityLocation(String location) =>
    location == communityPath || location.startsWith('$communityPath/');

/// Community & Event participation for the BUSINESS_OWNER. One association scope (from the
/// Company's IAM-confirmed memberships) is shared by every page below.
List<RouteBase> communityRoutes() => [
  ShellRoute(
    builder: (context, _, child) => _CommunityScope(child: child),
    routes: [
      GoRoute(path: communityPath, builder: (_, _) => const CommunityHomePage()),
      GoRoute(path: communityNewsPath, builder: (_, _) => const NewsListPage()),
      GoRoute(
        path: '$communityNewsPath/:id',
        builder: (_, s) => NewsDetailPage(
          articleId: s.pathParameters['id']!,
          tenantId: s.uri.queryParameters['tenantId'],
        ),
      ),
      GoRoute(path: communitySurveysPath, builder: (_, _) => const SurveyListPage()),
      GoRoute(
        path: '$communitySurveysPath/:id',
        builder: (_, s) => SurveyResponsePage(
          surveyId: s.pathParameters['id']!,
          tenantId: s.uri.queryParameters['tenantId'],
        ),
      ),
      GoRoute(path: communityVotingPath, builder: (_, _) => const VotingListPage()),
      GoRoute(
        path: '$communityVotingPath/:id',
        builder: (_, s) => BallotPage(sessionId: s.pathParameters['id']!),
      ),
      GoRoute(path: communityEventsPath, builder: (_, _) => const EventListPage()),
      GoRoute(
        path: '$communityEventsPath/:id',
        builder: (_, s) => EventDetailPage(eventId: s.pathParameters['id']!),
      ),
    ],
  ),
];

class _CommunityScope extends StatelessWidget {
  const _CommunityScope({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // The redirect policy only admits community routes for a resolved BUSINESS_OWNER @ COMPANY.
    final access = context.read<AuthBloc>().state.access;
    final companyId = access is ResolvedAccess ? access.scopeId ?? '' : '';
    return BlocProvider(
      key: ValueKey(companyId),
      create: (_) => CommunityScopeCubit(context.read<CommunityRepository>(), companyId)..load(),
      child: child,
    );
  }
}
