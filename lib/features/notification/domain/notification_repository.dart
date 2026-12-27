import '../../../core/network/realtime_subscription.dart';
import 'notification_models.dart';

/// The signed-in account's in-app inbox and Android push devices.
abstract interface class NotificationRepository {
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
  RealtimeSubscription? watchCreated(
    void Function() onChanged, {
    required void Function(bool live) onLive,
  });
}
