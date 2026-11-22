import '../../features/notification/presentation/notification_routes.dart';

import '../../features/account/presentation/account_route_paths.dart';

/// Routes of the BUSINESS_OWNER application (the only role the mobile app serves).
abstract final class BusinessRoutePaths {
  static const home = '/home';

  /// Every association notice of the company, opened from "Hôm nay".
  static const homeNotices = '/home/notices';
  static const account = AccountRoutePaths.account;
  static const notifications = notificationsPath;
  static const assistant = '/networking/ai-assistant';

  static const all = {home, account, notifications};
}
