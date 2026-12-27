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
  StreamSubscription<void>? _changes;
  Timer? _timer;
  bool _started = false;

  /// [followChanges]: also re-read after read / read-all done elsewhere in the app.
  void startLive({bool followChanges = true}) {
    if (_started) return;
    _started = true;
    if (followChanges) _changes = repository.changes.listen((_) => requestRefresh());
    _realtime = repository.watchCreated(
      requestRefresh,
      onLive: (live) {
        _poll(!live);
        // Catch up on anything that changed while no event could arrive.
        if (live) requestRefresh();
      },
    );
    _poll(_realtime?.live != true);
  }

  void _poll(bool enabled) {
    _timer?.cancel();
    _timer = enabled ? Timer.periodic(pollInterval, (_) => requestRefresh()) : null;
  }

  Future<void> stopLive() async {
    _started = false;
    _timer?.cancel();
    final realtime = _realtime?.cancel();
    _realtime = null;
    await _changes?.cancel();
    await realtime;
  }
}
