import 'package:bizconnect_mobile/features/payment/data/payment_mapping.dart';
import 'package:bizconnect_mobile/features/payment/presentation/widgets/external_refund_notice.dart';
import 'package:bizconnect_mobile/features/payment/presentation/widgets/invoice_card_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  test('An external refund recorded by the association is read from the invoice', () {
    final invoice = invoiceFromJson({
      'invoiceId': 'invoice',
      'status': 'PAID',
      'sourceType': 'EVENT_FEE',
      'externalRefund': {'amount': 150000, 'refundedOn': '2026-11-26', 'note': 'VCB 123'},
    });
    expect(invoice.refundedOn, '2026-11-26');
    expect(invoice.refundNote, 'VCB 123');
    expect(invoiceFromJson({'invoiceId': 'other', 'status': 'PAID'}).refundedOn, isNull);
  });

  testWidgets('The invoice row tells the business that the fee was paid back outside BizConnect', (
    tester,
  ) async {
    final invoice = invoiceFromJson({
      'invoiceId': 'invoice',
      'invoiceNumber': 'INV-1',
      'tenantId': 'tenant-a',
      'status': 'PAID',
      'sourceType': 'EVENT_FEE',
      'tenantName': 'Hiệp hội A',
      'totalAmount': 150000,
      'externalRefund': {'amount': 150000, 'refundedOn': '2026-11-26', 'note': 'VCB 123'},
    });
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: Column(
              children: [
                InvoiceCardHeader(
                  invoice: invoice,
                  status: 'PAID',
                  paid: true,
                  when: '26/11/2026',
                  number: 'INV-1',
                ),
                ExternalRefundNotice(invoice: invoice),
              ],
            ),
          ),
        ),
        GoRoute(
          path: '/support',
          builder: (_, state) => Text(state.uri.toString(), key: const Key('support')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();
    expect(find.text('Hiệp hội đã hoàn phí ngoài BizConnect ngày 26/11/2026'), findsOneWidget);
    // The bank reference to check against the statement, and a way to tell the association it never arrived.
    expect(find.textContaining('mã giao dịch VCB 123'), findsOneWidget);

    await tester.tap(find.text('Báo chưa nhận được tiền'));
    await tester.pumpAndSettle();
    final target = Uri.parse(tester.widget<Text>(find.byKey(const Key('support'))).data!);
    expect(target.path, '/support');
    expect(target.queryParameters['associationId'], 'tenant-a');
  });
}
