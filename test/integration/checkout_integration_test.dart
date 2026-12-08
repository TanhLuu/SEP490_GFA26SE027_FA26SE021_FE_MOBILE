import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/network/iam_paths.dart';
import 'package:bizconnect_mobile/core/storage/session_storage.dart';
import 'package:bizconnect_mobile/core/widgets/inline_alert.dart';
import 'package:bizconnect_mobile/features/payment/data/payment_repository.dart';
import 'test_app.dart';
import 'widget_driver.dart';

const summary =
    '/billing-payment/api/billing/invoices/invoice-a/checkout-summary?iamScopeType=COMPANY&iamScopeId=company-a';
const launch =
    '/billing-payment/api/billing/invoices/invoice-a/payment-intents?iamScopeType=COMPANY&iamScopeId=company-a';
const invoice = {
  'invoiceId': 'invoice-a',
  'status': 'ISSUED',
  'totalAmount': 10000,
  'remainingAmount': 10000,
  'paidAmount': 0,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TestApp app;
  tearDown(() {
    app.gateway.assertDone();
    app.dispose();
  });
  Future<void> login(WidgetTester tester) async {
    app = TestApp(checkout: true);
    app.loginReplies();
    await mountLogin(tester, app);
    await signIn(tester);
    await pumpUntil(tester, () => find.text('Owner: Integration Owner').evaluate().isNotEmpty);
  }

  testWidgets(
    'MOB-INT-PAY-001 retry keeps the persisted request ID and confirmed success updates the invoice UI',
    (tester) async {
      await login(tester);
      app.gateway.reply('GET', summary, invoice);
      app.gateway.expectReply(
        'POST',
        launch,
        () => null,
        failure: DioExceptionType.connectionError,
      );
      app.gateway.reply('GET', summary, invoice);
      app.gateway.reply('POST', launch, {
        'intent': {'paymentIntentId': 'intent-a', 'status': 'SUCCEEDED'},
        'payUrl': null,
      });
      final button = find.widgetWithText(FilledButton, 'Tiếp tục thanh toán');
      await tester.tap(button);
      await pumpUntil(tester, () => find.byType(InlineAlert).evaluate().isNotEmpty);
      final saved = await const SecurePaymentAttemptStore().read('account-a', 'invoice-a');
      expect(saved, isNotNull);
      await tester.tap(button);
      await pumpUntil(tester, () => find.text('Invoice updates: 1').evaluate().isNotEmpty);
      final posts = app.gateway.requests
          .where((r) => r.method == 'POST' && r.uri.path.endsWith('/payment-intents'))
          .toList();
      expect(posts, hasLength(2));
      expect(posts[0].body, {'clientRequestId': saved!.clientRequestId, 'returnToMobile': true});
      expect(posts[1].body, posts[0].body);
      expect(posts.every((r) => r.authorization == 'Bearer access-a'), isTrue);
      expect(await const SecurePaymentAttemptStore().read('account-a', 'invoice-a'), isNull);
    },
  );

  testWidgets(
    'MOB-INT-PAY-002 checkout session challenge rotates the token without replaying its POST',
    (tester) async {
      await login(tester);
      app.gateway.reply('GET', summary, invoice);
      app.gateway.reply('POST', launch, {'code': 'UNAUTHORIZED'}, status: 401);
      app.gateway.reply('POST', IamPaths.refresh, app.tokenBody('b'));
      await tester.tap(find.widgetWithText(FilledButton, 'Tiếp tục thanh toán'));
      await pumpUntil(tester, () => find.byType(InlineAlert).evaluate().isNotEmpty);
      expect(
        app.gateway.requests.where((r) => r.uri.path.endsWith('/payment-intents')),
        hasLength(1),
      );
      expect((await SecureSessionStorage().read())?['refreshToken'], 'refresh-b');
      expect(await const SecurePaymentAttemptStore().read('account-a', 'invoice-a'), isNotNull);
    },
  );

  testWidgets(
    'MOB-INT-PAY-003 observed provider funds retain the intent and show reconciliation feedback',
    (tester) async {
      await login(tester);
      app.gateway.reply('GET', summary, invoice);
      app.gateway.reply('POST', launch, {
        'intent': {'paymentIntentId': 'intent-a', 'status': 'PENDING', 'providerAmountPaid': 1000},
        'payUrl': 'https://pay.payos.vn/test',
      });
      await tester.tap(find.widgetWithText(FilledButton, 'Tiếp tục thanh toán'));
      await pumpUntil(
        tester,
        () => find.textContaining('Đã ghi nhận tiền tại PayOS').evaluate().isNotEmpty,
      );
      expect(
        (await const SecurePaymentAttemptStore().read('account-a', 'invoice-a'))?.paymentIntentId,
        'intent-a',
      );
      expect(app.invoiceUpdates.value, 0);
    },
  );
}
