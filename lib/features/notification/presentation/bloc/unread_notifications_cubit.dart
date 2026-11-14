import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/notification_repository.dart';

import 'notification_live_refresh.dart';

class UnreadNotificationsCubit extends Cubit<int?> with NotificationLiveRefresh<int?> {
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
