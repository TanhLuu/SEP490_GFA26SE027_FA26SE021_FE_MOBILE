import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/realtime_hub.dart';
import '../../domain/notification_repository.dart';

mixin NotificationLiveRefresh<S> on Cubit<S> {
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
      _connection = repository.realtimeConnection?.listen((connected) {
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
