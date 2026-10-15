import 'dart:async';

import '../../../core/network/api_client.dart';
import '../../../core/network/json_readers.dart';
import '../../../core/network/realtime_hub.dart';
import '../domain/notification_models.dart';

const _me = '/notification/api/notifications/me';

/// The signed-in account's in-app inbox through the Gateway. The account always comes from the
/// session; the URL never names it. No push service (FCM) is used: new notifications arrive over
/// the realtime hub while the app is open, with HTTP polling as the fallback.
class NotificationRepository {
  NotificationRepository(this.api, {this.hub});
  final ApiClient api;

  /// Notification realtime hub; null keeps the inbox on HTTP polling (tests, missing configuration).
  final RealtimeHub? hub;

  final _changes = StreamController<void>.broadcast();

  /// Same-app inbox changes (read / read-all), so the unread badge re-reads its count.
  Stream<void> get changes => _changes.stream;

  Future<InAppNotificationPage> list(
    int page, {
    bool unreadOnly = false,
    int pageSize = 20,
  }) async => InAppNotificationPage.fromJson(
    await api.get(
      _me,
      query: {'page': page, 'pageSize': pageSize, if (unreadOnly) 'unreadOnly': 'true'},
      authenticated: true,
    ),
  );

  Future<int> unreadCount() async {
    final count = jsonObject(
      await api.get('$_me/unread-count', authenticated: true),
    )['unreadCount'];
    return count is int && count >= 0 ? count : 0;
  }

  /// Idempotent on the server, so a replay after a session refresh is safe.
  Future<void> markRead(String notificationId) async {
    await api.post(
      '$_me/${Uri.encodeComponent(notificationId)}/read',
      body: const {},
      authenticated: true,
    );
    _changes.add(null);
  }

  Future<void> markAllRead() async {
    await api.post('$_me/read-all', body: const {}, authenticated: true);
    _changes.add(null);
  }

  /// "NotificationCreated" pushes for the signed-in account (metadata only; re-read via [list]).
  /// The server joins the account's group on connect, so no subscribe call is needed.
  /// Resolves null when realtime is unavailable.
  Future<RealtimeSubscription?> watchCreated(void Function() onCreated) async =>
      await hub?.listen('NotificationCreated', (_) => onCreated());
}
