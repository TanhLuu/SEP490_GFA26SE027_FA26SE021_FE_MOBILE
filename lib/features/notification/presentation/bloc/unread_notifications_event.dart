part of 'unread_notifications_bloc.dart';

sealed class UnreadNotificationsEvent {
  const UnreadNotificationsEvent();
}

final class UnreadNotificationsStartRequested extends UnreadNotificationsEvent {
  const UnreadNotificationsStartRequested();
}

final class UnreadNotificationsRefreshRequested extends UnreadNotificationsEvent {
  const UnreadNotificationsRefreshRequested();
}
