import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/features/company/presentation/company_profile_validation.dart';

void main() {
  test('MOB-COMPANY-001 [B] tax ID requires exactly ten digits', () {
    expect(validateCompanyTax('0123456789'), isNull);
    expect(validateCompanyTax('012345678'), isNotNull);
    expect(validateCompanyTax('01234567890'), isNotNull);
  });
  test('MOB-COMPANY-002 [A] domestic phone format is required', () {
    expect(validateCompanyPhone('0912345678'), isNull);
    expect(validateCompanyPhone('+84912345678'), isNotNull);
  });
  test('MOB-COMPANY-003 [A] invalid calendar date and future founding date are rejected', () {
    expect(validateCompanyDate('2024-02-29'), isNull);
    expect(validateCompanyDate('2025-02-29'), isNotNull);
    expect(validateCompanyDate('2999-01-01'), isNotNull);
  });
}
