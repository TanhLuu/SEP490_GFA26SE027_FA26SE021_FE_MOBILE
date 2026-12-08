import 'package:bizconnect_mobile/core/platform/payment_return_bridge.dart';
import 'package:flutter_test/flutter_test.dart';

const intent = 'b4028978-5aa9-5815-b9ea-b247f4d583f3';

void main() {
  for (final path in ['return', 'cancel']) {
    test('accepts trusted $path callback but only exposes the intent ID', () {
      final result = PaymentReturnBridge.parse(
        'https://bizsep490.xyz/payment/mobile/$path?paymentIntentId=$intent&status=PAID&cancel=true',
        coldStart: true,
      );
      expect(result?.intentId, intent);
      expect(result?.coldStart, isTrue);
    });
  }
  for (final url in [
    'https://evil.test/payment/mobile/return?paymentIntentId=$intent',
    'http://bizsep490.xyz/payment/mobile/return?paymentIntentId=$intent',
    'https://user@bizsep490.xyz/payment/mobile/return?paymentIntentId=$intent',
    'https://bizsep490.xyz:8443/payment/mobile/return?paymentIntentId=$intent',
    'https://bizsep490.xyz/payment/return?paymentIntentId=$intent',
    'https://bizsep490.xyz/payment/mobile/return?paymentIntentId=$intent&paymentIntentId=$intent',
    'https://bizsep490.xyz/payment/mobile/return?paymentIntentId=00000000-0000-0000-0000-000000000000',
    'https://bizsep490.xyz/payment/mobile/return?paymentIntentId=$intent#paid',
    'https://bizsep490.xyz/payment/mobile/return?status=PAID',
    'https://bizsep490.xyz/payment/mobile/return?paymentIntentId=%FF',
  ]) {
    test('rejects unsafe or incomplete callback: $url', () {
      expect(PaymentReturnBridge.parse(url, coldStart: false), isNull);
    });
  }
}
