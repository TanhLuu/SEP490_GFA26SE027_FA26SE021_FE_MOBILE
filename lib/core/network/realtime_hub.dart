import 'dart:async';

import 'package:signalr_netcore/signalr_client.dart';

import 'api_client.dart';

/// Gateway WebSocket hub paths (Backend `gateway/ocelot.json` hub routes `/{family}/hubs/{everything}`).
abstract final class HubPaths {
  static const b2bMessages = '/b2b-networking/hubs/b2b-messages';
  static const notifications = '/notification/hubs/notifications';
}

/// Handle returned by [RealtimeHub.listen]; cancelling leaves the server group and removes the handler.
abstract interface class RealtimeSubscription {
  Future<void> cancel();
}

/// Realtime boundary used by repositories. Events carry metadata only; data is re-read over REST.
abstract interface class RealtimeHub {
  /// Emits true/false when the connection is (re)established or lost.
  Stream<bool> get connection;
  bool get connected;

  /// Starts the hub (once), registers [handler] for [event] and joins a server group via [join].
  /// Resolves null when realtime is unavailable, so the caller keeps its HTTP polling fallback.
  Future<RealtimeSubscription?> listen(
    String event,
    void Function(Map<String, Object?> payload) handler, {
    HubCall? join,
    HubCall? leave,
  });

  Future<void> stop();
}

/// A hub method invocation such as `Subscribe(conversationId)`.
final class HubCall {
  const HubCall(this.method, this.args);
  final String method;
  final List<Object> args;
}

/// SignalR over the Gateway. Negotiation is skipped because the Gateway proxies hubs as WebSockets.
class SignalRRealtimeHub implements RealtimeHub {
  SignalRRealtimeHub({
    required String gatewayUrl,
    required String path,
    required this._tokens,
  }) : _url = '$gatewayUrl$path';

  final String _url;
  final AccessTokenSource _tokens;
  final _states = StreamController<bool>.broadcast();
  final _joins = <HubCall>[];
  HubConnection? _hub;
  Future<bool>? _starting;

  @override
  Stream<bool> get connection => _states.stream;

  @override
  bool get connected => _hub?.state == HubConnectionState.Connected;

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
    hub.onreconnecting(({error}) => _states.add(false));
    hub.onreconnected(({connectionId}) {
      _states.add(true);
      // Group membership belongs to the connection id: join again after a reconnect.
      for (final call in List.of(_joins)) {
        unawaited(_invoke(call));
      }
    });
    hub.onclose(({error}) {
      _states.add(false);
      _hub = null;
    });
    return hub;
  }

  Future<bool> _start() async {
    if (connected) return true;
    final pending = _starting;
    if (pending != null) return pending;
    if (await _tokens.validAccessToken() == null) return false;
    final hub = _hub ??= _build();
    final attempt = () async {
      try {
        await hub.start();
        _states.add(true);
        return true;
      } catch (_) {
        _hub = null;
        return false;
      }
    }();
    _starting = attempt;
    try {
      return await attempt;
    } finally {
      _starting = null;
    }
  }

  Future<void> _invoke(HubCall call) async {
    final hub = _hub;
    if (hub == null || !connected) return;
    try {
      await hub.invoke(call.method, args: call.args);
    } catch (_) {
      // A rejected join (for example a revoked connection) leaves the caller on HTTP polling.
    }
  }

  @override
  Future<RealtimeSubscription?> listen(
    String event,
    void Function(Map<String, Object?> payload) handler, {
    HubCall? join,
    HubCall? leave,
  }) async {
    if (!await _start()) return null;
    final hub = _hub!;
    void method(List<Object?>? arguments) {
      final first = arguments == null || arguments.isEmpty ? null : arguments.first;
      handler(first is Map ? first.map((key, value) => MapEntry('$key', value)) : const {});
    }

    hub.on(event, method);
    if (join != null) {
      _joins.add(join);
      await _invoke(join);
    }
    return _Subscription(() async {
      hub.off(event, method: method);
      if (join != null) _joins.remove(join);
      if (leave != null) await _invoke(leave);
    });
  }

  @override
  Future<void> stop() async {
    final hub = _hub;
    _hub = null;
    _joins.clear();
    if (hub != null) {
      try {
        await hub.stop();
      } catch (_) {}
    }
  }
}

final class _Subscription implements RealtimeSubscription {
  _Subscription(this._cancel);
  final Future<void> Function() _cancel;
  bool _done = false;

  @override
  Future<void> cancel() async {
    if (_done) return;
    _done = true;
    await _cancel();
  }
}
