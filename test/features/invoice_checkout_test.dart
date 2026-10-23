import 'dart:async';

import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/core/network/json_readers.dart';
import 'package:bizconnect_mobile/features/payment/data/payment_repository.dart';
import 'package:bizconnect_mobile/features/payment/presentation/bloc/invoice_checkout_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class _Attempts implements PaymentAttemptStore {
  final values = <String, Json>{};
  bool failWrite = false;
  @override
  Future<Json?> read(String accountId, String invoiceId) async => values['$accountId/$invoiceId'];
  @override
  Future<void> remove(String accountId, String invoiceId) async {
    values.remove('$accountId/$invoiceId');
  }

  @override
  Future<void> write(String accountId, String invoiceId, Json attempt) async {
    if (failWrite) throw const AppFailure(FailureCategory.unexpected);
    values['$accountId/$invoiceId'] = attempt;
  }
}

class _Payments extends PaymentRepository {
  _Payments(_Attempts attempts) : super(ApiClient(baseUrl: 'https://gateway.invalid'), attempts);
  Json summary = {'status': 'ISSUED', 'remainingAmount': 2000, 'paidAmount': 0};
  Json result = {
    'intent': {
      'paymentIntentId': 'intent',
      'clientRequestId': 'server-request',
      'status': 'PENDING',
    },
    'payUrl': 'https://pay.payos.vn/web/checkout',
  };
  final requests = <String>[];
  AppFailure? launchFailure;
  Completer<void>? hold;
  int refreshes = 0;
  @override
  Future<Json> checkoutSummary(String companyId, String invoiceId) async => summary;
  @override
  Future<Json> launch(String companyId, String invoiceId, String requestId) async {
    expect((companyId, invoiceId), ('company', 'invoice'));
    expect((await attempts.read('account', invoiceId))?['clientRequestId'], requestId);
    requests.add(requestId);
    if (hold != null) await hold!.future;
    if (launchFailure != null) throw launchFailure!;
    return result;
  }

  @override
  Future<void> refresh(String companyId, String id) async {
    refreshes++;
  }

  @override
  Future<Json> status(String companyId, String id) async => {
    'intent': {'status': 'SUCCEEDED'},
    'invoice': {'status': 'PAID'},
  };
}

void main() {
  InvoiceCheckoutCubit checkout(_Payments repository) =>
      InvoiceCheckoutCubit(repository, 'account', 'company', 'invoice');

  test(
    'persists before POST, recovers after failure and adopts the server request on reopen',
    () async {
      final attempts = _Attempts();
      final repository = _Payments(attempts)
        ..launchFailure = const AppFailure(FailureCategory.network);
      final first = checkout(repository);
      expect(await first.resume(), isNull);
      expect(first.state.failure?.category, FailureCategory.network);
      final request = repository.requests.single;
      await first.close();
      repository.launchFailure = null;
      final reopened = checkout(repository);
      expect(await reopened.resume(), 'https://pay.payos.vn/web/checkout');
      expect(repository.requests, [request, request]);
      expect(attempts.values['account/invoice'], {
        'clientRequestId': 'server-request',
        'paymentIntentId': 'intent',
      });
      await reopened.resume();
      expect(repository.requests.last, 'server-request');
      expect(attempts.values.toString(), isNot(contains('https:')));
      await reopened.close();
    },
  );

  test('a storage failure prevents any payment POST', () async {
    final repository = _Payments(_Attempts()..failWrite = true);
    final cubit = checkout(repository);
    await cubit.resume();
    expect(repository.requests, isEmpty);
    expect(cubit.state.failure, isNotNull);
    await cubit.close();
  });

  test('duplicate taps while the first launch is running do not create another request', () async {
    final gate = Completer<void>();
    final repository = _Payments(_Attempts())..hold = gate;
    final cubit = checkout(repository);
    final pending = cubit.resume();
    expect(await cubit.resume(), isNull);
    gate.complete();
    await pending;
    expect(repository.requests, hasLength(1));
    await cubit.close();
  });

  for (final status in ['PAID', 'VOID', 'DRAFT']) {
    test('does not launch a $status invoice', () async {
      final repository = _Payments(_Attempts())
        ..summary = {'status': status, 'remainingAmount': 2000, 'paidAmount': 0};
      final cubit = checkout(repository);
      expect(await cubit.resume(), isNull);
      expect(repository.requests, isEmpty);
      expect(cubit.state.refreshInvoice, isTrue);
      await cubit.close();
    });
  }

  test(
    'preserves collected money for reconciliation instead of opening another checkout',
    () async {
      final attempts = _Attempts();
      final repository = _Payments(attempts);
      repository.result['intent'] = {
        'status': 'CANCELLED',
        'paymentIntentId': 'intent',
        'providerAmountPaid': 1000,
      };
      final cubit = checkout(repository);
      expect(await cubit.resume(), isNull);
      expect(cubit.state.failure?.code, 'PAYMENT_REQUIRES_RECONCILIATION');
      expect(attempts.values['account/invoice']?['paymentIntentId'], 'intent');
      await cubit.close();
    },
  );

  for (final url in [
    'https://evil.test/pay',
    'http://pay.payos.vn/web/pay',
    'https://payos.vn.evil.test/pay',
    'https://user@pay.payos.vn/web/pay',
  ]) {
    test('rejects untrusted checkout URL $url', () async {
      final repository = _Payments(_Attempts());
      repository.result['payUrl'] = url;
      final cubit = checkout(repository);
      expect(await cubit.resume(), isNull);
      expect(cubit.state.failure?.code, 'PAYOS_PAYMENT_URL_INVALID');
      await cubit.close();
    });
  }

  for (final status in ['SUCCEEDED', 'CANCELLED', 'EXPIRED']) {
    test('does not open the returned link of a finished $status attempt', () async {
      final attempts = _Attempts();
      final repository = _Payments(attempts);
      repository.result['intent'] = {'status': status, 'paymentIntentId': 'intent'};
      final cubit = checkout(repository);
      expect(await cubit.resume(), isNull);
      expect(cubit.state.refreshInvoice, isTrue);
      expect(attempts.values, isEmpty);
      await cubit.close();
    });
  }

  test('rechecks Billing on return and clears a verified finished attempt', () async {
    final attempts = _Attempts();
    final repository = _Payments(attempts);
    final cubit = checkout(repository);
    await cubit.resume();
    await cubit.synchronize();
    expect(repository.refreshes, 1);
    expect(cubit.state.refreshInvoice, isTrue);
    expect(attempts.values, isEmpty);
    await cubit.close();
  });
}
