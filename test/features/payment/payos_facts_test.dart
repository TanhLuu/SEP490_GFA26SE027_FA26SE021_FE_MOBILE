import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/features/payment/presentation/widgets/payos_facts.dart';

void main() {
  testWidgets(
    'provider references and transfer times are displayed without replacing invoice identity',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PayOsFacts(
                status: {
                  'invoice': {'invoiceNumber': 'INV-test'},
                  'intent': {
                    'providerReference': '123',
                    'providerAmountPaid': 1000,
                    'providerDetails': {'createdAt': '2026-10-18T00:00:00Z', 'transactions': []},
                  },
                },
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Thông tin đối chiếu PayOS'));
      await tester.pumpAndSettle();
      expect(find.text('INV-test'), findsOneWidget);
      expect(find.text('123'), findsOneWidget);
      expect(find.text('2026-10-18 07:00:00'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('legacy details can be absent without inventing provider dates', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PayOsFacts(
            status: {
              'intent': {'providerReference': '123'},
              'invoice': {},
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Thông tin đối chiếu PayOS'));
    await tester.pumpAndSettle();
    expect(find.text('Tạo link trên PayOS'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
