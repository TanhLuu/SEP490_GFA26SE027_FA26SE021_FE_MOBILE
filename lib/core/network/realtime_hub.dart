import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:signalr_netcore/signalr_client.dart';

import 'api_client.dart';
import 'realtime_subscription.dart';

export 'realtime_subscription.dart';

/// Gateway WebSocket hub paths (Backend `gateway/ocelot.json` hub routes `/{family}/hubs/{everything}`).
abstract final class HubPaths {
  static const b2bMessages = '/b2b-networking/hubs/b2b-messages';
  static const notifications = '/notification/hubs/notifications';
}

/// Realtime boundary used by repositories. Events carry metadata only; data is re-read over REST.
abstract interface class RealtimeHub {
  /// Calls [handler] for each of [events] until the subscription is cancelled. [join] and [leave]
  /// enter and leave the server group the events are sent to, when there is one. The hub connects by
  /// itself and, however a connection was lost, restores every listener on the next one.
  ///
  /// [onLive] reports each later change of [RealtimeSubscription.live]. Events may have been missed
  /// while it was false, so callers re-read once when it turns true.
  RealtimeSubscription listen(
    List<String> events,
    void Function(Map<String, Object?> payload) handler, {
    HubCall? join,
    HubCall? leave,
    void Function(bool live)? onLive,
  });

  /// Closes the connection and drops every listener (the session ended).
  Future<void> stop();
}

/// A hub method invocation such as `Subscribe(conversationId)`.
@immutable
final class HubCall {
  const HubCall(this.method, this.args);
  final String method;
  final List<Object> args;

  @override
  bool operator ==(Object other) =>
      other is HubCall && other.method == method && listEquals(other.args, args);
  @override
  int get hashCode => Object.hash(method, Object.hashAll(args));
}

/// SignalR over the Gateway. Negotiation is skipped because the Gateway proxies hubs as WebSockets.
///
/// Listeners belong to this hub, not to one connection: SignalR gives up after a longer loss and a
/// new connection knows neither the handlers nor the groups of the previous one.
class SignalRRealtimeHub implements RealtimeHub {
  SignalRRealtimeHub({required String gatewayUrl, required String path, required this._tokens})
    : _url = '$gatewayUrl$path';

  /// Wait before opening a closed connection again or repeating a join the server did not accept.
  static const _retryDelay = Duration(seconds: 10);

  final String _url;
  final AccessTokenSource _tokens;
  final _listeners = <_Listener>{};
  HubConnection? _hub;
  Timer? _retry;

  bool get _connected => _hub?.state == HubConnectionState.Connected;

  @override
  RealtimeSubscription listen(
    List<String> events,
    void Function(Map<String, Object?> payload) handler, {
    HubCall? join,
    HubCall? leave,
    void Function(bool live)? onLive,
  }) {
    final listener = _Listener(events, handler, join, leave, onLive, _cancel)
      ..live = join == null && _connected;
    _listeners.add(listener);
    if (_hub case final hub?) listener.attach(hub);
    _advance();
    return listener;
  }

  HubConnection _build() {
    final hub = HubConnectionBuilder()
        .withUrl(
          _url,
          options: HttpConnectionOptions(
            skipNegotiation: true,
            transport: HttpTransportType.WebSockets,
            accessTokenFactory: () async => await _tokens.validAccessToken() ?? '',
          ),
        )
        .withAutomaticReconnect(retryDelays: [0, 2000, 5000, 10000, 30000])
        .build();
    for (final listener in _listeners) {
      listener.attach(hub);
    }
    hub.onreconnecting(({error}) {
      if (_hub == hub) _lost();
    });
    hub.onreconnected(({connectionId}) {
      if (_hub == hub) _advance();
    });
    hub.onclose(({error}) {
      if (_hub != hub) return;
      _hub = null;
      _lost();
      _retryLater();
    });
    return hub;
  }

  /// Moves every waiting listener one step closer to live: opens the connection when there is none,
  /// joins when it is up. While SignalR is still opening or reconnecting there is nothing to do; both
  /// end here again.
  void _advance() {
    if (_listeners.isEmpty) return;
    if (_hub == null) {
      unawaited(_open());
    } else if (_connected) {
      for (final listener in _listeners.where((l) => !l.live && !l.joining).toList()) {
        unawaited(_join(listener));
      }
    }
  }

  void _retryLater() {
    _retry ??= Timer(_retryDelay, () {
      _retry = null;
      _advance();
    });
  }

  void _lost() {
    for (final listener in _listeners.toList()) {
      listener.setLive(false);
    }
  }

  Future<void> _open() async {
    final hub = _hub = _build();
    try {
      if (await _tokens.validAccessToken() == null) throw StateError('No session.');
      await hub.start();
    } catch (_) {
      if (_hub != hub) return;
      _hub = null;
      _retryLater();
      return;
    }
    if (_hub == hub) {
      _advance();
    } else {
      // The session ended while the connection was opening.
      await _close(hub);
    }
  }

  Future<void> _join(_Listener listener) async {
    final hub = _hub!;
    var joined = true;
    if (listener.join case final join?) {
      listener.joining = true;
      try {
        // The server answers false when it cannot let this listener in, for good or for the moment.
        joined = await hub.invoke(join.method, args: join.args) != false;
      } catch (_) {
        joined = false;
      }
      listener.joining = false;
    }
    if (_hub != hub || !_connected || !_listeners.contains(listener)) return;
    if (joined) {
      listener.setLive(true);
    } else {
      _retryLater();
    }
  }

  Future<void> _cancel(_Listener listener) async {
    if (!_listeners.remove(listener)) return;
    if (_listeners.isEmpty) {
      _retry?.cancel();
      _retry = null;
    }
    final hub = _hub;
    if (hub == null) return;
    listener.detach(hub);
    final leave = listener.leave;
    // Another screen may listen to the same group; the server knows it once per connection.
    if (leave == null || !_connected || _listeners.any((l) => l.join == listener.join)) return;
    try {
      await hub.invoke(leave.method, args: leave.args);
    } catch (_) {
      // The group ends with the connection anyway.
    }
  }

  @override
  Future<void> stop() async {
    final hub = _hub;
    _hub = null;
    _retry?.cancel();
    _retry = null;
    _lost();
    _listeners.clear();
    if (hub != null) await _close(hub);
  }

  Future<void> _close(HubConnection hub) async {
    try {
      await hub.stop();
    } catch (_) {}
  }
}

final class _Listener implements RealtimeSubscription {
  _Listener(this.events, this._handler, this.join, this.leave, this._onLive, this._cancel);
  final List<String> events;
  final void Function(Map<String, Object?> payload) _handler;
  final HubCall? join;
  final HubCall? leave;
  final void Function(bool live)? _onLive;
  final Future<void> Function(_Listener listener) _cancel;

  @override
  bool live = false;

  /// The join was sent and the server has not answered yet.
  bool joining = false;

  void attach(HubConnection hub) {
    for (final event in events) {
      hub.on(event, _receive);
    }
  }

  void detach(HubConnection hub) {
    for (final event in events) {
      hub.off(event, method: _receive);
    }
  }

  void _receive(List<Object?>? arguments) {
    final first = arguments == null || arguments.isEmpty ? null : arguments.first;
    _handler(first is Map ? first.map((key, value) => MapEntry('$key', value)) : const {});
  }

  void setLive(bool value) {
    if (live == value) return;
    live = value;
    _onLive?.call(value);
  }

  @override
  Future<void> cancel() => _cancel(this);
}
