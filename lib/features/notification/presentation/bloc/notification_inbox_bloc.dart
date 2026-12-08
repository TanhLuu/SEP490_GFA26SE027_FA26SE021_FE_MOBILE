import '../../../../core/bloc/bloc_reply.dart';

export '../../../../core/bloc/bloc_reply.dart';
import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';

import '../../domain/notification_repository.dart';
import '../../domain/notification_models.dart';

import '../../../../core/error/as_failure.dart';
import 'notification_live_refresh.dart';

part 'notification_inbox_event.dart';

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
    this.asOf,
  });

  final List<InAppNotification> items;
  final int page;
  final bool hasMore;
  final int unreadCount;
  final bool loading;
  final bool busy;
  final AppFailure? failure;
  final AppFailure? actionFailure;
  final DateTime? asOf;

  NotificationInboxState copy({
    List<InAppNotification>? items,
    int? page,
    bool? hasMore,
    int? unreadCount,
    bool? loading,
    bool? busy,
    AppFailure? failure,
    AppFailure? actionFailure,
    DateTime? asOf,
  }) => NotificationInboxState(
    items: items ?? this.items,
    page: page ?? this.page,
    hasMore: hasMore ?? this.hasMore,
    unreadCount: unreadCount ?? this.unreadCount,
    loading: loading ?? this.loading,
    busy: busy ?? this.busy,
    failure: failure,
    actionFailure: actionFailure,
    asOf: asOf ?? this.asOf,
  );
}

/// The inbox page: newest first, "load more" paging, read / read-all.
class NotificationInboxBloc extends Bloc<NotificationInboxEvent, NotificationInboxState>
    with NotificationLiveRefresh<NotificationInboxState> {
  NotificationInboxBloc(
    this.repository, {
    this.pollInterval = const Duration(seconds: 60),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(const NotificationInboxState()) {
    on<NotificationInboxStartRequested>(_onStart);
    on<NotificationInboxRefreshRequested>((event, emit) => event.settle(() => _refresh(emit)));
    on<NotificationInboxLoadMoreRequested>(_onLoadMore);
    on<NotificationInboxMarkReadRequested>(_onMarkRead);
    on<NotificationInboxMarkAllReadRequested>(_onMarkAllRead);
    on<NotificationInboxDeleteAllRequested>(
      (event, emit) => event.settle(() => _deleteAll(event.before, emit)),
    );
  }

  @override
  final NotificationRepository repository;
  @override
  final Duration pollInterval;
  final DateTime Function() _clock;
  int _revision = 0;

  Future<void> _onStart(
    NotificationInboxStartRequested event,
    Emitter<NotificationInboxState> emit,
  ) async {
    await _refresh(emit);
    // Read changes made elsewhere (another inbox, a push opened) are re-read too.
    startLive();
  }

  @override
  void requestRefresh() => add(NotificationInboxRefreshRequested());

  /// Re-reads the first page (new notifications appear on top).
  Future<void> _refresh(Emitter<NotificationInboxState> emit) async {
    if (state.busy) return;
    final revision = ++_revision;
    try {
      final first = await repository.list(1);
      if (isClosed || revision != _revision) return;
      emit(
        state.copy(
          items: first.items,
          page: 1,
          hasMore: first.hasMore,
          unreadCount: first.unreadCount,
          loading: false,
          asOf: first.asOf,
        ),
      );
    } catch (error) {
      if (!isClosed && revision == _revision) {
        emit(state.copy(loading: false, failure: asFailure(error)));
      }
    }
  }

  Future<void> _onLoadMore(
    NotificationInboxLoadMoreRequested event,
    Emitter<NotificationInboxState> emit,
  ) async {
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
      if (!isClosed) emit(state.copy(busy: false, actionFailure: asFailure(error)));
    }
  }

  Future<void> _onMarkRead(
    NotificationInboxMarkReadRequested event,
    Emitter<NotificationInboxState> emit,
  ) {
    final NotificationInboxMarkReadRequested(:notification) = event;
    return event.settle(() async {
      if (state.busy) return false;
      if (!notification.unread) return true;
      final revision = _revision;
      try {
        await repository.markRead(notification.id);
        if (isClosed || revision != _revision) return true;
        final at = _clock();
        emit(
          state.copy(
            items: [for (final n in state.items) n.id == notification.id ? n.read(at) : n],
            unreadCount: state.unreadCount > 0 ? state.unreadCount - 1 : 0,
          ),
        );
        return true;
      } catch (error) {
        if (!isClosed) emit(state.copy(actionFailure: asFailure(error)));
        return false;
      }
    });
  }

  Future<void> _onMarkAllRead(
    NotificationInboxMarkAllReadRequested event,
    Emitter<NotificationInboxState> emit,
  ) async {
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
      if (!isClosed) emit(state.copy(busy: false, actionFailure: asFailure(error)));
    }
  }

  Future<bool> _deleteAll(DateTime before, Emitter<NotificationInboxState> emit) async {
    if (state.busy) return false;
    ++_revision;
    emit(state.copy(busy: true));
    try {
      await repository.deleteAll(before);
      if (isClosed) return true;
      // Invalidate loaded pages before reading the server; new notifications may already exist.
      emit(state.copy(items: [], page: 0, hasMore: false, unreadCount: 0, busy: false));
      await _refresh(emit);
      return true;
    } catch (error) {
      if (!isClosed) emit(state.copy(busy: false, actionFailure: asFailure(error)));
      return false;
    }
  }

  @override
  Future<void> close() async {
    await stopLive();
    return super.close();
  }
}
