import 'package:go_router/go_router.dart';
import 'pages/application_page.dart';
import 'pages/membership_page.dart';
import 'pages/member_detail_page.dart';

const membershipsPath = '/memberships';
const invitationsPath = '/memberships/invitations';
const intakePath = '/memberships/apply';
const applicationsPath = '/memberships/applications';

String membershipDetailPath(String id) => '/memberships/detail/$id';

/// A membership opened on its "Gói hội viên" section.
String membershipPackagesPath(String id) => '${membershipDetailPath(id)}?section=packages';

List<RouteBase> membershipRoutes() => [
  GoRoute(path: membershipsPath, builder: (_, _) => const MembershipPage()),
  GoRoute(path: invitationsPath, builder: (_, _) => const MembershipPage(invitations: true)),
  GoRoute(path: intakePath, builder: (_, _) => const MembershipIntakePage()),
  GoRoute(path: applicationsPath, builder: (_, _) => const MembershipPage(applications: true)),
  GoRoute(
    path: '/memberships/applications/:id',
    builder: (_, s) => ApplicationPage(id: s.pathParameters['id']!),
  ),
  GoRoute(
    path: '/memberships/detail/:id',
    builder: (_, s) => MemberDetailPage(
      id: s.pathParameters['id']!,
      packages: s.uri.queryParameters['section'] == 'packages',
    ),
  ),
];
