import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/features/membership/presentation/pages/package_promotion.dart';

void main() {
  final package = <String, dynamic>{
    'packageId': 'package',
    'price': 1200000,
    'promotion': {
      'promotionId': 'promo',
      'name': 'Ưu đãi tháng 11',
      'discountType': 'PERCENT',
      'discountValue': 20,
      'maxDiscountAmount': null,
      'endsAt': '2099-11-30T16:59:59Z',
      'remainingRedemptions': 7,
      'newPurchaseDiscount': 240000,
      'renewalDiscount': null,
    },
  };
  Widget host(Widget child) => MaterialApp(home: Scaffold(body: child));

  test('money uses dot grouping and discounts read in Vietnamese', () {
    expect(formatMoney(1200000), '1.200.000 đ');
    expect(formatMoney(950), '950 đ');
    expect(describeDiscount({'discountType': 'PERCENT', 'discountValue': 12.5}), 'Giảm 12.5%');
    expect(
      describeDiscount({
        'discountType': 'PERCENT',
        'discountValue': 20,
        'maxDiscountAmount': 300000,
      }),
      'Giảm 20% (tối đa 300.000 đ)',
    );
    expect(describeDiscount({'discountType': 'AMOUNT', 'discountValue': 150000}), 'Giảm 150.000 đ');
  });

  testWidgets('a new purchase sees the reduced price, deadline and remaining uses', (tester) async {
    await tester.pumpWidget(host(PackagePromotionNote(package: package, renewal: false)));
    expect(find.text('Ưu đãi tháng 11 · Giảm 20%'), findsOneWidget);
    expect(find.textContaining('960.000 đ'), findsOneWidget);
    expect(find.textContaining('còn 7 lượt'), findsOneWidget);
  });

  testWidgets('a renewal is told the promotion is for new purchases only', (tester) async {
    await tester.pumpWidget(host(PackagePromotionNote(package: package, renewal: true)));
    expect(find.text('Khuyến mãi chỉ áp dụng khi mua gói mới.'), findsOneWidget);
  });

  testWidgets('a purchase shows the discount frozen on it', (tester) async {
    await tester.pumpWidget(
      host(
        const PurchaseDiscountNote(
          term: {'promotionName': 'Ưu đãi tháng 10', 'discountAmount': 120000},
          price: 1200000,
        ),
      ),
    );
    expect(
      find.text('Khuyến mãi Ưu đãi tháng 10: -120.000 đ · Phải trả 1.080.000 đ'),
      findsOneWidget,
    );
  });
}
