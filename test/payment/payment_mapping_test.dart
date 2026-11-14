import 'package:bizconnect_mobile/features/payment/data/payment_mapping.dart';
import 'package:bizconnect_mobile/features/payment/domain/payment_repository.dart';
import 'package:bizconnect_mobile/features/payment/presentation/bloc/payment_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Billing amounts and provider transfers retain their distinct values', () {
    final status = paymentStatusFromJson({
      'invoice': {'status': 'ISSUED', 'totalAmount': 100000, 'paidAmount': 1000},
      'intent': {
        'status': 'PENDING',
        'providerAmountPaid': 1000,
        'providerDetails': {
          'transactions': [
            {'reference': 'bank-a', 'amount': 1000, 'occurredAt': '2026-11-13T00:00:00Z'},
          ],
        },
      },
    });
    expect(status.invoice.totalAmount, 100000);
    expect(status.intent.providerDetails.transactions.single.reference, 'bank-a');
    final state = PaymentState(paymentInvoiceId: 'invoice', paymentPending: true, status: status);
    expect(state.hasUnsettledFunds, isTrue);
    expect(state.canCheckout, isFalse);
  });

  test('Saved attempts preserve the storage keys used to recover an interrupted POST', () {
    const attempt = SavedPaymentAttempt(clientRequestId: 'request', paymentIntentId: 'intent');
    final payload = savedAttemptToJson(attempt);
    expect(payload, {'clientRequestId': 'request', 'paymentIntentId': 'intent'});
    final restored = savedAttemptFromJson(payload);
    expect(restored.clientRequestId, 'request');
    expect(restored.paymentIntentId, 'intent');
  });

  test('Missing provider metadata remains absent and malformed amounts fail at the boundary', () {
    final intent = paymentIntentFromJson({});
    expect(intent.hasValues, isFalse);
    expect(intent.providerAmountPaid, isNull);
    expect(intent.providerDetails.transactions, isEmpty);
    expect(() => invoiceFromJson({'paidAmount': 'invalid'}), throwsA(isA<TypeError>()));
  });
}
