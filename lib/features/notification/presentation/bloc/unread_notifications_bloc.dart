import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/notification_repository.dart';

import 'notification_live_refresh.dart';

part 'unread_notifications_event.dart';

class UnreadNotificationsBloc extends Bloc<UnreadNotificationsEvent, int?>
    with NotificationLiveRefresh<int?> {
  UnreadNotificationsBloc(this.repository, {this.pollInterval = const Duration(seconds: 60)})
    : super(null) {
    on<UnreadNotificationsStartRequested>(_onStart);
    on<UnreadNotificationsRefreshRequested>((event, emit) => _refresh(emit));
  }

  @override
  final NotificationRepository repository;
  @override
  final Duration pollInterval;
  int _revision = 0;

  Future<void> _onStart(UnreadNotificationsStartRequested event, Emitter<int?> emit) async {
    startLive();
    await _refresh(emit);
  }

  @override
  void requestRefresh() => add(const UnreadNotificationsRefreshRequested());

  Future<void> _refresh(Emitter<int?> emit) async {
    final revision = ++_revision;
    try {
      final count = await repository.unreadCount();
      if (!isClosed && revision == _revision) emit(count);
    } catch (_) {
      // The badge is advisory: keep the last known count.
    }
  }

  @override
  Future<void> close() async {
    await stopLive();
    return super.close();
  }
}
