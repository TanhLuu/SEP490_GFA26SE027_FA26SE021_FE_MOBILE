import 'package:go_router/go_router.dart';

import '../../community/presentation/community_routes.dart';
import '../../company/presentation/company_routes.dart';
import '../../support/presentation/support_pages.dart';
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
    'B2B_CONNECTION' => '/networking/connections/${Uri.encodeComponent(id)}',
    'B2B_MEETING' => '/networking/meetings/${Uri.encodeComponent(id)}',
    'B2B_INTRODUCTION' => '/networking/introductions',
    'COMPANY' => companyPath,
    'COMPANY_VERIFICATION' => companyVerificationPath,
    'SUPPORT_REQUEST' => supportRequestPath(id),
    'MEMBERSHIP' => '/memberships/detail/${Uri.encodeComponent(id)}',
    'MEMBERSHIP_APPLICATION' => '/memberships/applications/${Uri.encodeComponent(id)}',
    'ARTICLE' =>
      '${communityArticlePath(id)}${notification.tenantId == null ? '' : '?tenantId=${Uri.encodeComponent(notification.tenantId!)}'}',
    'NOTICE' =>
      '${communityNoticePath(id)}${notification.tenantId == null ? '' : '?tenantId=${Uri.encodeComponent(notification.tenantId!)}'}',
    'SURVEY' =>
      '${communitySurveyPath(id)}${notification.tenantId == null ? '' : '?tenantId=${Uri.encodeComponent(notification.tenantId!)}'}',
    'VOTING_SESSION' =>
      '${communityBallotPath(id)}${notification.tenantId == null ? '' : '?tenantId=${Uri.encodeComponent(notification.tenantId!)}'}',
    'EVENT' => communityEventPath(id),
    _ => null,
  };
}
