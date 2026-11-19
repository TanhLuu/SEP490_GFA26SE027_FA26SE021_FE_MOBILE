import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/realtime_hub.dart';
import '../../domain/notification_repository.dart';

/// Keeps a notification bloc current: realtime when connected, HTTP polling otherwise, and
/// read changes made elsewhere in the app. [requestRefresh] adds the bloc's refresh event.
mixin NotificationLiveRefresh<S> on BlocBase<S> {
  NotificationRepository get repository;
  Duration get pollInterval;
  void requestRefresh();

  RealtimeSubscription? _realtime;
  StreamSubscription<bool>? _connection;
  StreamSubscription<void>? _changes;
  Timer? _timer;
  bool _started = false;
  int _generation = 0;

  /// [followChanges]: also re-read after read / read-all done elsewhere in the app.
  void startLive({bool followChanges = true}) {
    if (_started) return;
    _started = true;
    final generation = ++_generation;
    if (followChanges) _changes = repository.changes.listen((_) => requestRefresh());
    _poll(true);
    repository.watchCreated(requestRefresh).then((subscription) {
      if (subscription == null) return;
      if (isClosed || generation != _generation) {
        subscription.cancel();
        return;
      }
      _realtime = subscription;
      _poll(false);
      _connection = repository.realtimeConnection?.listen((connected) {
        if (isClosed) return;
        _poll(!connected);
        if (connected) requestRefresh();
      });
    });
  }

  void _poll(bool enabled) {
    _timer?.cancel();
    _timer = enabled ? Timer.periodic(pollInterval, (_) => requestRefresh()) : null;
  }

  Future<void> stopLive() async {
    _started = false;
    _generation++;
    _timer?.cancel();
    await _changes?.cancel();
    await _connection?.cancel();
    await _realtime?.cancel();
  }
}
