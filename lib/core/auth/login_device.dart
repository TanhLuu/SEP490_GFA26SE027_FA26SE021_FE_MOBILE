import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// An installation identifier, kept across sign-out and app updates. Never a hardware identifier.
class LoginDeviceStore {
  LoginDeviceStore({FlutterSecureStorage? storage, MethodChannel? channel})
    : _storage = storage ?? const FlutterSecureStorage(),
      _channel = channel ?? const MethodChannel('vn.bizconnect/login-device');

  static const identifierKey = 'bizconnect.iam.deviceIdentifier';
  final FlutterSecureStorage _storage;
  final MethodChannel _channel;
  Future<Map<String, String>>? _loading;

  Future<Map<String, String>> load() => _loading ??= _load().whenComplete(() => _loading = null);

  Future<Map<String, String>> _load() async {
    var identifier = await _storage.read(key: identifierKey);
    if (identifier == null || identifier.isEmpty || identifier.length > 512) {
      final random = Random.secure();
      identifier = base64UrlEncode(List.generate(32, (_) => random.nextInt(256)));
      await _storage.write(key: identifierKey, value: identifier);
    }
    Map<String, dynamic>? metadata;
    try {
      metadata = await _channel.invokeMapMethod<String, dynamic>('metadata');
    } on MissingPluginException {
      // Non-Android targets keep the installation identity without inventing a device model.
    } on PlatformException {
      // A missing display name must not prevent a valid login.
    }
    String? field(String key, int limit) {
      final value = metadata?[key];
      if (value is! String || value.trim().isEmpty) return null;
      final text = value.trim();
      return text.length > limit ? text.substring(0, limit) : text;
    }

    return {
      'identifier': identifier,
      if (field('name', 150) case final String name) 'name': name,
      if (field('platform', 50) case final String platform) 'platform': platform,
    };
  }
}
