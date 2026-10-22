import 'package:bizconnect_mobile/features/company/presentation/company_profile_validation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('rejects malformed or non-ten-digit taxes', () {
    final taxes = [
      '012345678',
      '01234567890',
      '0123456789001',
      '0123456789-001',
      '01234a6789',
      '０１２３４５６７８９',
    ];
    expect(taxes.map(validateCompanyTax).toList(), everyElement(isNotNull));
  });
  test('rejects malformed company phones', () {
    final phones = [
      '1901234567',
      '090123456',
      '09012345678',
      '+84901234567',
      '090 123 4567',
      '090-123-4567',
      '090.1234567',
      '０９０１２３４５６７',
    ];
    expect(phones.map(validateCompanyPhone).toList(), everyElement(isNotNull));
  });
  test('accepts ten ASCII digits and keeps the leading zero', () {
    expect(validateCompanyTax('0123456789'), isNull);
    expect(validateCompanyPhone('0901234567'), isNull);
    expect(validateCompanyTax(' 0123456789 '), isNull);
    expect(validateCompanyPhone(' 0901234567 '), isNull);
    expect(validateCompanyTax(''), isNotNull);
    expect(validateCompanyPhone(''), isNotNull);
  });
}
