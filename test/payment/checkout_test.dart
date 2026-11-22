import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/network/json_readers.dart';
import 'package:bizconnect_mobile/features/payment/presentation/bloc/invoice_checkout_bloc.dart';
import 'package:bizconnect_mobile/features/payment/domain/payment_repository.dart';
import '../support/fakes.dart';

void main() {
  late FakePayments repository;
  late InvoiceCheckoutBloc bloc;
  setUp(() {
    repository = FakePayments();
    bloc = InvoiceCheckoutBloc(repository, 'account-a', 'company-a', 'invoice-a');
  });
  tearDown(() => bloc.close());
  test('MOB-PAY-001 [N] pending invoice opens the verified HTTPS PayOS URL', () async {
    expect(
      await bloc.ask(InvoiceCheckoutResumeRequested()),
      'https://pay.payos.vn/checkout/fixture',
    );
    expect(repository.requestIds, hasLength(1));
    expect((await repository.attempts.read('account-a', 'invoice-a'))?.paymentIntentId, 'intent-a');
  });
  test('MOB-PAY-002 [A] failed network attempt retains its identity for retry', () async {
    repository.onLaunch = () async => throw const AppFailure(FailureCategory.network);
    expect(await bloc.ask(InvoiceCheckoutResumeRequested()), isNull);
    expect(bloc.state.failure!.category, FailureCategory.network);
    repository.onLaunch = null;
    await bloc.ask(InvoiceCheckoutResumeRequested());
    expect(repository.requestIds, hasLength(2));
    expect(repository.requestIds[0], repository.requestIds[1]);
  });
  test('MOB-PAY-003 [A] provider funds block reopening checkout until reconciliation', () async {
    repository.launched['intent'] = {
      'paymentIntentId': 'intent-a',
      'status': 'PENDING',
      'providerAmountPaid': 1000,
    };
    expect(await bloc.ask(InvoiceCheckoutResumeRequested()), isNull);
    expect(bloc.state.failure!.code, 'PAYMENT_REQUIRES_RECONCILIATION');
  });
  test('MOB-PAY-004 [A] lookalike provider host is rejected', () async {
    repository.launched['payUrl'] = 'https://payos.vn.attacker.example/a';
    expect(await bloc.ask(InvoiceCheckoutResumeRequested()), isNull);
    expect(bloc.state.failure!.code, 'PAYOS_PAYMENT_URL_INVALID');
  });
  test('MOB-PAY-005 [A] insecure provider URL is rejected', () async {
    repository.launched['payUrl'] = 'http://pay.payos.vn/a';
    expect(await bloc.ask(InvoiceCheckoutResumeRequested()), isNull);
    expect(bloc.state.failure!.code, 'PAYOS_PAYMENT_URL_INVALID');
  });
  test(
    'MOB-PAY-006 [N] paid invoice removes pending reference and does not launch again',
    () async {
      await repository.attempts.write(
        'account-a',
        'invoice-a',
        const SavedPaymentAttempt(clientRequestId: 'old-request'),
      );
      repository.summary = {'status': 'PAID', 'remainingAmount': 0};
      expect(await bloc.ask(InvoiceCheckoutResumeRequested()), isNull);
      expect(repository.requestIds, isEmpty);
      expect(await repository.attempts.read('account-a', 'invoice-a'), isNull);
      expect(bloc.state.refreshInvoice, isTrue);
    },
  );
  test('MOB-PAY-007 [A] rapid second tap cannot launch concurrent checkout', () async {
    final pending = Completer<Json>();
    repository.onLaunch = () => pending.future;
    final first = bloc.ask(InvoiceCheckoutResumeRequested());
    await Future<void>.delayed(Duration.zero);
    expect(await bloc.ask(InvoiceCheckoutResumeRequested()), isNull);
    pending.complete(repository.launched);
    await first;
    expect(repository.requestIds, hasLength(1));
  });
  test(
    'MOB-PAY-008 [N] returning from browser refreshes server status before clearing attempt',
    () async {
      await bloc.ask(InvoiceCheckoutResumeRequested());
      repository.launched['intent'] = {'status': 'SUCCEEDED'};
      bloc.add(const InvoiceCheckoutSynchronizeRequested());
      await pumpEventQueue();
      expect(repository.refreshCalls, 1);
      expect(await repository.attempts.read('account-a', 'invoice-a'), isNull);
      expect(bloc.state.refreshInvoice, isTrue);
    },
  );
}
