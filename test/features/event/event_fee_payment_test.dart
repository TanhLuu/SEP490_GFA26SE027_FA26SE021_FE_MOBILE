import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/core/network/json_readers.dart';
import 'package:bizconnect_mobile/features/event/presentation/bloc/event_fee_payment_cubit.dart';
import 'package:bizconnect_mobile/features/payment/data/payment_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_http_adapter.dart';

const _company = '11111111-1111-4111-8111-111111111111';
const _invoice = '44444444-4444-4444-8444-444444444444';
const _intent = '55555555-5555-4555-8555-555555555555';
const _billing = '/billing-payment/api/billing';

class _Tokens implements AccessTokenSource {
  @override
  Future<String?> validAccessToken() async => 'test-only';
  @override
  Future<String?> refreshAccessToken() async => 'rotated';
  @override
  Future<void> onAuthenticationLost() async {}
}

class _Attempts implements PaymentAttemptStore {
  @override
  Future<void> remove(String accountId, String invoiceId) async {
    values.remove('$accountId/$invoiceId');
  }

  final values = <String, Json>{};
  @override
  Future<Json?> read(String accountId, String invoiceId) async => values['$accountId/$invoiceId'];
  @override
  Future<void> write(String accountId, String invoiceId, Json attempt) async =>
      values['$accountId/$invoiceId'] = attempt;
}

void main() {
  test(
    'launches once with a persisted request id, then confirms after the gateway reports success',
    () async {
      var paid = false;
      final http = FakeHttpAdapter({
        'POST $_billing/invoices/$_invoice/payment-intents': (_) => (
          200,
          {
            'intent': {'paymentIntentId': _intent, 'status': 'PENDING'},
            'payUrl': 'https://pay.payos.vn/web/abc',
          },
        ),
        'POST $_billing/payment-intents/$_intent/refresh': (_) => (200, {'status': 'PENDING'}),
        'GET $_billing/payment-intents/$_intent': (_) => (
          200,
          {
            'intent': {'paymentIntentId': _intent, 'status': paid ? 'SUCCEEDED' : 'PENDING'},
            'invoice': {'invoiceId': _invoice},
          },
        ),
      });
      final attempts = _Attempts();
      final repository = PaymentRepository(
        ApiClient(baseUrl: 'https://gateway.invalid', dio: Dio()..httpClientAdapter = http)
          ..tokens = _Tokens(),
        attempts,
      );
      var reloaded = 0;
      final cubit = EventFeePaymentCubit(
        repository,
        'account',
        _company,
        _invoice,
        onPaid: () async => reloaded++,
      );
      await cubit.start();
      expect(cubit.state.started, isFalse);

      await cubit.pay();
      expect(cubit.state.payUrl, 'https://pay.payos.vn/web/abc');
      final launch = http.callsTo('POST $_billing/invoices/$_invoice/payment-intents').single;
      final requestId = (launch.body as Map)['clientRequestId'];
      expect(attempts.values['account/$_invoice'], {
        'clientRequestId': requestId,
        'paymentIntentId': _intent,
      });

      // A reopened screen recovers the same intent instead of charging again.
      final reopened = EventFeePaymentCubit(repository, 'account', _company, _invoice);
      await reopened.start();
      expect((reopened.state.started, reopened.state.intentStatus), (true, 'PENDING'));
      await reopened.pay();
      expect(
        http
            .callsTo('POST $_billing/invoices/$_invoice/payment-intents')
            .map((r) => (r.body as Map)['clientRequestId']),
        [requestId, requestId],
      );

      paid = true;
      await cubit.check();
      expect(cubit.state.paid, isTrue);
      expect(reloaded, 1);
      expect(http.callsTo('POST $_billing/payment-intents/$_intent/refresh'), hasLength(1));
    },
  );
}
