part of 'notification_inbox_bloc.dart';

sealed class NotificationInboxEvent {
  const NotificationInboxEvent();
}

final class NotificationInboxDeleteAllRequested extends NotificationInboxEvent with Reply<bool> {
  NotificationInboxDeleteAllRequested(this.before);
  final DateTime before;
}

final class NotificationInboxStartRequested extends NotificationInboxEvent {
  const NotificationInboxStartRequested();
}

final class NotificationInboxLoadMoreRequested extends NotificationInboxEvent {
  const NotificationInboxLoadMoreRequested();
}

final class NotificationInboxMarkReadRequested extends NotificationInboxEvent with Reply<bool> {
  NotificationInboxMarkReadRequested(this.notification);
  final InAppNotification notification;
}

final class NotificationInboxMarkAllReadRequested extends NotificationInboxEvent {
  const NotificationInboxMarkAllReadRequested();
}

/// Re-reads the first page (pull to refresh, realtime, polling).
final class NotificationInboxRefreshRequested extends NotificationInboxEvent with Reply<void> {
  NotificationInboxRefreshRequested();
}
