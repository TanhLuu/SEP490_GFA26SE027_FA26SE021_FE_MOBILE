import 'package:go_router/go_router.dart';
import 'pages/support_list_page.dart';
import 'pages/support_detail_page.dart';

const supportPath = '/support';
String supportRequestPath(String id) => '$supportPath/${Uri.encodeComponent(id)}';

List<RouteBase> supportRoutes() => [
  GoRoute(
    path: supportPath,
    builder: (_, state) =>
        SupportListPage(initialTenantId: state.uri.queryParameters['associationId']),
  ),
  GoRoute(
    path: '$supportPath/:id',
    builder: (_, state) => SupportDetailPage(requestId: state.pathParameters['id']!),
  ),
];
