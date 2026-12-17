import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_models.dart';
import 'package:bizconnect_mobile/features/networking/domain/trade_details.dart';

void main() {
  test('MOB-TRADE-001 [N] sell post sends specification, minimum order and packaging', () {
    const trade = TradeDetails(
      quantity: 1000,
      unitId: 'thung',
      specification: 'Ly giấy 12oz',
      minOrderQuantity: 100,
      packContentQuantity: 50,
      packContentUnitId: 'cai',
    );
    expect(trade.validate(), isNull);
    expect(trade.toInput(), containsPair('minOrderQuantity', 100));
    expect(trade.toInput(), containsPair('packContentUnitId', 'cai'));
  });

  test('MOB-TRADE-002 [A] minimum order above the offered quantity is rejected', () {
    const trade = TradeDetails(quantity: 100, unitId: 'thung', minOrderQuantity: 101);
    expect(trade.validate(), isNotNull);
  });

  test('MOB-TRADE-003 [A] packaging needs an inner unit different from the post unit', () {
    const missing = TradeDetails(quantity: 10, unitId: 'thung', packContentQuantity: 50);
    const same = TradeDetails(
      quantity: 10,
      unitId: 'thung',
      packContentQuantity: 50,
      packContentUnitId: 'thung',
    );
    expect(missing.validate(), isNotNull);
    expect(same.validate(), isNotNull);
  });

  test('MOB-TRADE-004 [N] stored suggestions read the sourcing plan', () {
    final data = StoredRecommendations.fromJson({
      'status': 'READY',
      'refreshing': false,
      'items': <Object>[],
      'supplyPlan': {
        'mode': 'BUYER_SOURCING',
        'status': 'PARTIAL',
        'targetQuantity': 800000,
        'unitName': 'cái',
        'allocatedQuantity': 550000,
        'coveragePercent': 68,
        'sufficientPartnerCount': 0,
        'parts': [
          {
            'companyId': 'a',
            'displayName': 'Công ty A',
            'postTitle': 'Bán ly giấy',
            'partnerQuantityText': '300.000 cái',
            'allocatedQuantity': 300000,
            'sharePercent': 37,
            'timeStatus': 'UNKNOWN',
          },
        ],
        'notes': ['Mới gom được 550.000 cái / 800.000 cái (68%).'],
      },
    });
    expect(data.supplyPlan?.status, 'PARTIAL');
    expect(data.supplyPlan?.parts.single.displayName, 'Công ty A');
    expect(data.supplyPlan?.notes.single, contains('68%'));
  });

  test('MOB-TRADE-005 [B] a list without a plan still reads', () {
    final data = StoredRecommendations.fromJson({
      'status': 'PENDING',
      'refreshing': true,
      'items': <Object>[],
    });
    expect(data.supplyPlan, isNull);
  });

  test('MOB-TRADE-006 [B] basic keyword lists retain their fallback label', () {
    final data = StoredRecommendations.fromJson({
      'status': 'READY',
      'refreshing': false,
      'rankingMethod': 'BASIC_KEYWORD',
      'items': <Object>[],
      'supplyPlan': null,
    });

    expect(data.isBasicFallback, isTrue);
    expect(data.without('company-1').isBasicFallback, isTrue);
    expect(data.supplyPlan, isNull);
  });
}
