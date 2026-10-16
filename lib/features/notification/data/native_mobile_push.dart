import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

enum PushPermission { allowed, denied, undecided }

abstract interface class NativeMobilePush {
  Future<bool> initialize();
  Future<PushPermission> permission({bool request = false});
  Future<void> register();
  Future<void> unregister();
  Stream<String> get registered;
  Stream<String> get opened;
  Stream<void> get arrived;
  Future<void> dispose();
}

@pragma('vm:entry-point')
Future<void> firebaseBackgroundNotification(RemoteMessage message) async {
  // Android displays the notification payload. Never load IAM tokens or business data in this isolate.
  try {
    await Firebase.initializeApp();
  } catch (_) {
    /* Optional Firebase configuration is absent. */
  }
}

class FirebaseNativeMobilePush implements NativeMobilePush {
  static const _enabled = bool.fromEnvironment('FCM_ENABLED', defaultValue: true);
  final _registered = StreamController<String>.broadcast();
  final _opened = StreamController<String>.broadcast();
  final _arrived = StreamController<void>.broadcast();
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  bool _ready = false;
  @override
  Stream<String> get registered => _registered.stream;
  @override
  Stream<String> get opened => _opened.stream;
  @override
  Stream<void> get arrived => _arrived.stream;

  @override
  Future<bool> initialize() async {
    if (_ready) return true;
    if (!_enabled || kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseBackgroundNotification);
      _subscriptions.add(
        FirebaseMessaging.instance.onRegistered.listen(
          _registered.add,
          onError: (_) =>
              _registered.addError(const FormatException('FCM registration unavailable')),
        ),
      );
      _subscriptions.add(FirebaseMessaging.onMessage.listen((_) => _arrived.add(null)));
      _subscriptions.add(
        FirebaseMessaging.onMessageOpenedApp.listen((message) => _opened.add(_target(message))),
      );
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) _opened.add(_target(initial));
      _ready = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  static String _target(RemoteMessage message) {
    final value = message.data['notificationId'];
    return value is String &&
            RegExp(r'^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$').hasMatch(value)
        ? value
        : '';
  }

  @override
  Future<PushPermission> permission({bool request = false}) async {
    final settings = request
        ? await FirebaseMessaging.instance.requestPermission()
        : await FirebaseMessaging.instance.getNotificationSettings();
    return switch (settings.authorizationStatus) {
      AuthorizationStatus.authorized || AuthorizationStatus.provisional => PushPermission.allowed,
      AuthorizationStatus.denied => PushPermission.denied,
      _ => PushPermission.undecided,
    };
  }

  @override
  Future<void> register() => FirebaseMessaging.instance.register();
  @override
  Future<void> unregister() async {
    if (!_ready) return;
    await FirebaseMessaging.instance.setAutoInitEnabled(false);
    await FirebaseMessaging.instance.unregister();
  }

  @override
  Future<void> dispose() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _registered.close();
    await _opened.close();
    await _arrived.close();
  }
}
