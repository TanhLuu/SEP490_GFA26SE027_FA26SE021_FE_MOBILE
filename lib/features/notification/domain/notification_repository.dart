import '../../../core/network/realtime_subscription.dart';
import 'notification_models.dart';

/// The signed-in account's in-app inbox and Android push devices.
abstract interface class NotificationRepository {
  /// True/false when realtime (re)connects or drops; null when only HTTP polling is available.
  Stream<bool>? get realtimeConnection;
  Stream<void> get changes;
  void refreshFromPush();
  Future<InAppNotification> get(String id);
  Future<bool> pushAvailable();
  Future<String> registerPush(String fid, {String? previousDeviceId});
  Future<void> revokePush(String id);
  Future<void> revokeAllPush();
  Future<InAppNotificationPage> list(int page, {bool unreadOnly = false, int pageSize = 20});
  Future<int> unreadCount();
  Future<void> markRead(String notificationId);
  Future<void> markAllRead();
  Future<void> deleteAll(DateTime before);
  Future<RealtimeSubscription?> watchCreated(void Function() onCreated);
}
