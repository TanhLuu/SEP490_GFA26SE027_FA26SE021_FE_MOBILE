import 'package:bizconnect_mobile/features/payment/data/payment_mapping.dart';
import 'package:bizconnect_mobile/features/payment/presentation/widgets/invoice_card_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
      'status': 'PAID',
      'sourceType': 'EVENT_FEE',
      'tenantName': 'Hiệp hội A',
      'totalAmount': 150000,
      'externalRefund': {'amount': 150000, 'refundedOn': '2026-11-26'},
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InvoiceCardHeader(
            invoice: invoice,
            status: 'PAID',
            paid: true,
            when: '26/11/2026',
            number: 'INV-1',
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Hiệp hội đã hoàn phí ngoài BizConnect ngày 26/11/2026'), findsOneWidget);
  });
}
