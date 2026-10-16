import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final class PushDeviceBinding {
  const PushDeviceBinding(this.accountId, this.deviceId);
  final String accountId;
  final String deviceId;
}

abstract interface class PushDeviceStorage {
  Future<bool> optedIn();
  Future<void> setOptedIn(bool enabled);
  Future<PushDeviceBinding?> binding();
  Future<void> saveBinding(PushDeviceBinding? binding);
}

class SecurePushDeviceStorage implements PushDeviceStorage {
  const SecurePushDeviceStorage();
  static const _storage = FlutterSecureStorage();
  static const _bindingKey = 'bizconnect.push.binding';
  static const _optInKey = 'bizconnect.push.optIn';
  @override
  Future<bool> optedIn() async => await _storage.read(key: _optInKey) == 'true';
  @override
  Future<void> setOptedIn(bool enabled) => _storage.write(key: _optInKey, value: '$enabled');
  @override
  Future<PushDeviceBinding?> binding() async {
    try {
      final raw = await _storage.read(key: _bindingKey);
      if (raw == null) return null;
      final data = jsonDecode(raw);
      return data is Map && data['accountId'] is String && data['deviceId'] is String
          ? PushDeviceBinding(data['accountId'] as String, data['deviceId'] as String)
          : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveBinding(PushDeviceBinding? binding) => binding == null
      ? _storage.delete(key: _bindingKey)
      : _storage.write(
          key: _bindingKey,
          value: jsonEncode({'accountId': binding.accountId, 'deviceId': binding.deviceId}),
        );
}
