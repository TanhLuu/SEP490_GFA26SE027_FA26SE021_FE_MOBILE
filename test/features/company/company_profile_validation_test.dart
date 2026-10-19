import 'package:bizconnect_mobile/features/company/presentation/company_profile_validation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final tax in [
    '012345678',
    '01234567890',
    '0123456789001',
    '0123456789-001',
    '01234a6789',
    '０１２３４５６７８９',
  ]) {
    test(
      'rejects malformed or non-ten-digit tax $tax',
      () => expect(validateCompanyTax(tax), isNotNull),
    );
  }
  for (final phone in [
    '1901234567',
    '090123456',
    '09012345678',
    '+84901234567',
    '090 123 4567',
    '090-123-4567',
    '090.1234567',
    '０９０１２３４５６７',
  ]) {
    test('rejects malformed phone $phone', () => expect(validateCompanyPhone(phone), isNotNull));
  }
  test('accepts ten ASCII digits and keeps the leading zero', () {
    expect(validateCompanyTax('0123456789'), isNull);
    expect(validateCompanyPhone('0901234567'), isNull);
    expect(validateCompanyTax(' 0123456789 '), isNull);
    expect(validateCompanyPhone(' 0901234567 '), isNull);
    expect(validateCompanyTax(''), isNotNull);
    expect(validateCompanyPhone(''), isNotNull);
  });
}
