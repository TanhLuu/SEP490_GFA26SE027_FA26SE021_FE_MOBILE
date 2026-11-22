import 'package:bizconnect_mobile/features/networking/domain/trade_details.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 11, 14);

  test('a repost drops a delivery window that has ended and keeps the terms', () {
    final trade = TradeDetails(
      priceBasis: 'PER_UNIT',
      price: 2500,
      quantity: 20000,
      unitId: 'cai',
      requiredFrom: DateTime.utc(2026, 10, 1),
      requiredUntil: DateTime.utc(2026, 11, 1),
    );

    final repost = trade.forRepost(now);

    expect(repost.requiredFrom, isNull);
    expect(repost.requiredUntil, isNull);
    expect((repost.priceBasis, repost.price, repost.quantity, repost.unitId), (
      'PER_UNIT',
      2500,
      20000,
      'cai',
    ));
  });

  test('a repost keeps a delivery window that is still open', () {
    final trade = TradeDetails(requiredUntil: DateTime.utc(2026, 12, 1));

    expect(trade.forRepost(now), same(trade));
  });
}
