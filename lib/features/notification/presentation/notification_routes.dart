import 'package:go_router/go_router.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import 'package:bizconnect_mobile/features/company/company_api.dart';
import 'package:bizconnect_mobile/features/support/support_api.dart';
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
  final tenantId = notification.tenantId;
  String scoped(String path) =>
      tenantId == null ? path : '$path?tenantId=${Uri.encodeComponent(tenantId)}';
  return switch (notification.objectType) {
    'B2B_CONNECTION' => '/networking/connections/${Uri.encodeComponent(id)}',
    'B2B_MEETING' => '/networking/meetings/${Uri.encodeComponent(id)}',
    'B2B_INTRODUCTION' => '/networking/introductions',
    'COMPANY' => companyPath,
    'COMPANY_VERIFICATION' => companyVerificationPath,
    'SUPPORT_REQUEST' => supportRequestPath(id),
    'MEMBERSHIP' => '/memberships/detail/${Uri.encodeComponent(id)}',
    'MEMBERSHIP_APPLICATION' => '/memberships/applications/${Uri.encodeComponent(id)}',
    'ARTICLE' => scoped(communityArticlePath(id)),
    'NOTICE' => scoped(communityNoticePath(id)),
    'SURVEY' => scoped(communitySurveyPath(id)),
    'VOTING_SESSION' => scoped(communityBallotPath(id)),
    'EVENT' => scoped(communityEventPath(id)),
    _ => null,
  };
}
