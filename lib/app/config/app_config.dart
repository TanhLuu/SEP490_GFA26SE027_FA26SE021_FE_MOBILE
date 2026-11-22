import 'package:flutter/foundation.dart';

/// Build-time configuration supplied with `--dart-define` (see docs/AUTH-FLOW.md "Configuration").
/// No host is hard-coded: an emulator, device and deployment each need a different Gateway origin.
class AppConfig {
  const AppConfig({required this.apiGatewayUrl});

  /// API Gateway origin without a trailing slash, e.g. `https://api.example.com`.
  final String apiGatewayUrl;

  static const _apiGatewayDefine = String.fromEnvironment('API_GATEWAY_URL');

  /// Returns null when the Gateway origin is missing or unsafe; the app then shows a configuration
  /// error instead of silently calling a wrong host. Release builds require HTTPS.
  static AppConfig? fromEnvironment({String raw = _apiGatewayDefine, bool release = kReleaseMode}) {
    final value = raw.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(value);
    if (uri == null || uri.host.isEmpty || !(uri.scheme == 'https' || uri.scheme == 'http')) {
      return null;
    }
    if (release && uri.scheme != 'https') return null;
    return AppConfig(apiGatewayUrl: value);
  }
}
