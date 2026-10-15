import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/app_failure.dart';
import '../../../core/network/realtime_hub.dart';
import '../data/notification_repository.dart';
import '../domain/notification_models.dart';

AppFailure _failure(Object error) =>
    error is AppFailure ? error : const AppFailure(FailureCategory.unexpected);

/// Realtime first; HTTP polling only while the hub is unavailable or disconnected. Re-reads once on
/// every reconnect, since pushes sent meanwhile were missed.
mixin _LiveRefresh<S> on Cubit<S> {
  NotificationRepository get repository;
  Duration get pollInterval;
  Future<void> refresh();

  RealtimeSubscription? _realtime;
  StreamSubscription<bool>? _connection;
  StreamSubscription<void>? _changes;
  Timer? _timer;

  /// [followChanges]: also re-read after read / read-all done elsewhere in the app.
  void startLive({bool followChanges = true}) {
    if (followChanges) _changes = repository.changes.listen((_) => refresh());
    _poll(true);
    repository.watchCreated(refresh).then((subscription) {
      if (subscription == null) return;
      if (isClosed) {
        subscription.cancel();
        return;
      }
      _realtime = subscription;
      _poll(false);
      _connection = repository.hub?.connection.listen((connected) {
        if (isClosed) return;
        _poll(!connected);
        if (connected) refresh();
      });
    });
  }

  void _poll(bool enabled) {
    _timer?.cancel();
    _timer = enabled ? Timer.periodic(pollInterval, (_) => refresh()) : null;
  }

  Future<void> stopLive() async {
    _timer?.cancel();
    await _changes?.cancel();
    await _connection?.cancel();
    await _realtime?.cancel();
  }
}

/// Unread badge of the signed-in account.
class UnreadNotificationsCubit extends Cubit<int?> with _LiveRefresh<int?> {
  UnreadNotificationsCubit(this.repository, {this.pollInterval = const Duration(seconds: 60)})
    : super(null);

  @override
  final NotificationRepository repository;
  @override
  final Duration pollInterval;

  Future<void> start() async {
    startLive();
    await refresh();
  }

  @override
  Future<void> refresh() async {
    try {
      final count = await repository.unreadCount();
      if (!isClosed) emit(count);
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

final class NotificationInboxState {
  const NotificationInboxState({
    this.items = const [],
    this.page = 0,
    this.hasMore = false,
    this.unreadCount = 0,
    this.loading = true,
    this.busy = false,
    this.failure,
    this.actionFailure,
  });

  final List<InAppNotification> items;
  final int page;
  final bool hasMore;
  final int unreadCount;
  final bool loading;
  final bool busy;
  final AppFailure? failure;
  final AppFailure? actionFailure;

  NotificationInboxState copy({
    List<InAppNotification>? items,
    int? page,
    bool? hasMore,
    int? unreadCount,
    bool? loading,
    bool? busy,
    AppFailure? failure,
    AppFailure? actionFailure,
  }) => NotificationInboxState(
    items: items ?? this.items,
    page: page ?? this.page,
    hasMore: hasMore ?? this.hasMore,
    unreadCount: unreadCount ?? this.unreadCount,
    loading: loading ?? this.loading,
    busy: busy ?? this.busy,
    failure: failure,
    actionFailure: actionFailure,
  );
}

/// The inbox page: newest first, "load more" paging, read / read-all.
class NotificationInboxCubit extends Cubit<NotificationInboxState>
    with _LiveRefresh<NotificationInboxState> {
  NotificationInboxCubit(
    this.repository, {
    this.pollInterval = const Duration(seconds: 60),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(const NotificationInboxState());

  @override
  final NotificationRepository repository;
  @override
  final Duration pollInterval;
  final DateTime Function() _clock;

  Future<void> start() async {
    await refresh();
    // This cubit makes the read changes itself and applies them locally.
    startLive(followChanges: false);
  }

  /// Re-reads the first page (new notifications appear on top).
  @override
  Future<void> refresh() async {
    try {
      final first = await repository.list(1);
      if (isClosed) return;
      emit(
        state.copy(
          items: first.items,
          page: 1,
          hasMore: first.hasMore,
          unreadCount: first.unreadCount,
          loading: false,
        ),
      );
    } catch (error) {
      if (!isClosed) emit(state.copy(loading: false, failure: _failure(error)));
    }
  }

  Future<void> loadMore() async {
    if (state.busy || !state.hasMore) return;
    emit(state.copy(busy: true));
    try {
      final next = await repository.list(state.page + 1);
      if (isClosed) return;
      final known = {for (final n in state.items) n.id};
      emit(
        state.copy(
          items: [...state.items, ...next.items.where((n) => !known.contains(n.id))],
          page: next.page,
          hasMore: next.hasMore,
          unreadCount: next.unreadCount,
          busy: false,
        ),
      );
    } catch (error) {
      if (!isClosed) emit(state.copy(busy: false, actionFailure: _failure(error)));
    }
  }

  Future<bool> markRead(InAppNotification notification) async {
    if (!notification.unread) return true;
    try {
      await repository.markRead(notification.id);
      if (isClosed) return true;
      final at = _clock();
      emit(
        state.copy(
          items: [for (final n in state.items) n.id == notification.id ? n.read(at) : n],
          unreadCount: state.unreadCount > 0 ? state.unreadCount - 1 : 0,
        ),
      );
      return true;
    } catch (error) {
      if (!isClosed) emit(state.copy(actionFailure: _failure(error)));
      return false;
    }
  }

  Future<void> markAllRead() async {
    if (state.busy) return;
    emit(state.copy(busy: true));
    try {
      await repository.markAllRead();
      if (isClosed) return;
      final at = _clock();
      emit(
        state.copy(items: [for (final n in state.items) n.read(at)], unreadCount: 0, busy: false),
      );
    } catch (error) {
      if (!isClosed) emit(state.copy(busy: false, actionFailure: _failure(error)));
    }
  }

  @override
  Future<void> close() async {
    await stopLive();
    return super.close();
  }
}
