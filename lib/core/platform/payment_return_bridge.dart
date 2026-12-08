import 'dart:async';
import 'package:flutter/services.dart';
import '../network/json_readers.dart' show isReference;

class PaymentReturn {
  const PaymentReturn(this.intentId, this.coldStart);
  final String intentId;
  final bool coldStart;
}

/// Native navigation signal only. Neither status nor amount in a redirect proves payment.
class PaymentReturnBridge {
  static const _channel = MethodChannel('vn.bizconnect/payment-return');
  final _events = StreamController<PaymentReturn>.broadcast();
  bool _disposed = false;
  Stream<PaymentReturn> get returns => _events.stream;

  static PaymentReturn? parse(Object? value, {required bool coldStart}) {
    try {
      return _parse(value, coldStart: coldStart);
    } on FormatException {
      return null;
    }
  }

  static PaymentReturn? _parse(Object? value, {required bool coldStart}) {
    if (value is! String || value.length > 8192) return null;
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != 'bizsep490.xyz' ||
        uri.userInfo.isNotEmpty ||
        uri.hasPort ||
        uri.fragment.isNotEmpty ||
        !const ['/payment/mobile/return', '/payment/mobile/cancel'].contains(uri.path)) {
      return null;
    }
    final ids = uri.queryParametersAll['paymentIntentId'];
    if (ids == null || ids.length != 1 || !isReference(ids.single)) {
      return null;
    }
    return PaymentReturn(ids.single, coldStart);
  }

  Future<void> start() async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'returned') _accept(call.arguments, false);
    });
    try {
      final initial = await _channel.invokeMethod<String>('initial');
      _accept(initial, true);
    } on MissingPluginException {
      // No Android navigation channel on desktop or widget-test hosts.
    } on PlatformException {
      // Browser navigation must not prevent normal app startup or manual payment checks.
    }
  }

  void _accept(Object? value, bool coldStart) {
    final result = parse(value, coldStart: coldStart);
    if (!_disposed && result != null) _events.add(result);
  }

  void dispose() {
    _disposed = true;
    _channel.setMethodCallHandler(null);
    unawaited(_events.close());
  }
}
