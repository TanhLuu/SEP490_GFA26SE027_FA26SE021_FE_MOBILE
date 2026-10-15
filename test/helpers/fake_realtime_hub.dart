import 'dart:async';

import 'package:bizconnect_mobile/core/network/realtime_hub.dart';

/// In-memory hub: records joins and lets the test push server events.
class FakeHub implements RealtimeHub {
  FakeHub({this.available = true});
  final bool available;
  final joins = <HubCall>[];
  final leaves = <HubCall>[];
  final _handlers = <String, void Function(Map<String, Object?>)>{};
  final _states = StreamController<bool>.broadcast();

  void push(String event, Map<String, Object?> payload) => _handlers[event]?.call(payload);
  void drop() => _states.add(false);

  @override
  Stream<bool> get connection => _states.stream;
  @override
  bool get connected => available;

  @override
  Future<RealtimeSubscription?> listen(
    String event,
    void Function(Map<String, Object?> payload) handler, {
    HubCall? join,
    HubCall? leave,
  }) async {
    if (!available) return null;
    _handlers[event] = handler;
    if (join != null) joins.add(join);
    return _FakeSubscription(() {
      _handlers.remove(event);
      if (leave != null) leaves.add(leave);
    });
  }

  @override
  Future<void> stop() async {}
}

class _FakeSubscription implements RealtimeSubscription {
  _FakeSubscription(this._onCancel);
  final void Function() _onCancel;
  @override
  Future<void> cancel() async => _onCancel();
}
