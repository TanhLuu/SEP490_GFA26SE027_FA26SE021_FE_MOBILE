import 'package:go_router/go_router.dart';

import '../../community/presentation/community_routes.dart';
import '../domain/notification_models.dart';
import 'notification_pages.dart';

const notificationsPath = '/notifications';

List<RouteBase> notificationRoutes() => [
  GoRoute(path: notificationsPath, builder: (_, _) => const NotificationsPage()),
];

/// Where a notification leads. Current topics: membership decisions / renewals and published events.
String? notificationTarget(InAppNotification notification) {
  final id = notification.objectId;
  if (id == null) return null;
  return switch (notification.objectType) {
    'MEMBERSHIP' => '/memberships/detail/${Uri.encodeComponent(id)}',
    'MEMBERSHIP_APPLICATION' => '/memberships/applications/${Uri.encodeComponent(id)}',
    'EVENT' => communityEventPath(id),
    _ => null,
  };
}
