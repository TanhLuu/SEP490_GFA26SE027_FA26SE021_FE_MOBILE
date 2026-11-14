import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/features/networking/domain/trade_details.dart';
import 'package:bizconnect_mobile/features/networking/domain/recent_units.dart';

void main() {
  const catalog = [
    MeasurementUnit('m2', 'm²', code: 'DVT-STD-M2'),
    MeasurementUnit('m3', 'm³', code: 'DVT-STD-M3'),
    MeasurementUnit('m', 'm', code: 'DVT-STD-M'),
    MeasurementUnit('mm', 'mm', code: 'DVT-STD-MM'),
    MeasurementUnit('tan', 'tấn', code: 'DVT-STD-TAN'),
    MeasurementUnit('kg', 'kg', code: 'DVT-STD-KG'),
  ];
  List<String> names(String term) => rankUnits(catalog, term).map((x) => x.name).toList();

  test('MOB-TRADE-006 [N] typing m2, m3 or a word without accents finds the unit', () {
    expect(names('m2'), ['m²']);
    expect(names('M3'), ['m³']);
    expect(names('tan'), ['tấn']);
  });

  test('MOB-TRADE-007 [N] everyday names find seeded units and exact names rank first', () {
    expect(names('khối'), ['m³']);
    expect(names('ký'), ['kg']);
    expect(names('m').first, 'm');
  });

  test('MOB-TRADE-008 [B] recent units keep the six latest choices, newest first', () {
    for (final id in ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'b']) {
      RecentUnits.remember(id);
    }
    expect(RecentUnits.ids, ['b', 'g', 'f', 'e', 'd', 'c']);
  });
}
