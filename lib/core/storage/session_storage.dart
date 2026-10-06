import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persistence for the IAM token pair. Only [SecureSessionStorage] is used in the app; the
/// interface lets tests substitute an in-memory fake.
abstract interface class SessionStorage {
  Future<Map<String, String>?> read();
  Future<void> write(Map<String, String> session);
  Future<void> clear();
}

/// Stores tokens in the platform keystore (Android Keystore-backed ciphers / iOS Keychain,
/// this-device-only). Never SharedPreferences, and never the password or MFA codes.
class SecureSessionStorage implements SessionStorage {
  SecureSessionStorage([FlutterSecureStorage? storage])
    : _storage =
          storage ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
          );

  static const _key = 'bizconnect.iam.session';
  final FlutterSecureStorage _storage;

  @override
  Future<Map<String, String>?> read() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw == null) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return decoded.map((key, value) => MapEntry('$key', '$value'));
    } catch (_) {
      // Unreadable or corrupted keystore entry: treat as signed out and drop it.
      await clear();
      return null;
    }
  }

  @override
  Future<void> write(Map<String, String> session) =>
      _storage.write(key: _key, value: jsonEncode(session));

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } catch (_) {
      // Nothing more can be done; the in-memory session is already cleared by the caller.
    }
  }
}
