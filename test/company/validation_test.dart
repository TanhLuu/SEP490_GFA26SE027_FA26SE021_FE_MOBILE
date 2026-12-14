import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/widgets/record_form.dart';
import 'package:bizconnect_mobile/features/company/presentation/company_profile_validation.dart';

void main() {
  test(
    'MOB-COMPANY-001 [B] tax ID has 10 digits, or 13 for a branch, with a valid check digit',
    () {
      expect(validateCompanyTax('0101248141'), isNull);
      expect(validateCompanyTax('0101248141-001'), isNull);
      expect(validateCompanyTax('0101248141001'), isNull);
      expect(validateCompanyTax('0101248142'), isNotNull);
      expect(validateCompanyTax('0101248141-000'), isNotNull);
      expect(validateCompanyTax('012345678'), isNotNull);
      expect(validateCompanyTax('01234567890'), isNotNull);
    },
  );
  test('MOB-COMPANY-002 [A] domestic phone format is required', () {
    expect(validateCompanyPhone('0912345678'), isNull);
    expect(validateCompanyPhone('+84912345678'), isNotNull);
  });
  test('MOB-COMPANY-003 [A] invalid calendar date and future founding date are rejected', () {
    expect(validateCompanyDate('2024-02-29'), isNull);
    expect(validateCompanyDate('2025-02-29'), isNotNull);
    expect(validateCompanyDate('2999-01-01'), isNotNull);
  });
  test('MOB-COMPANY-004 [B] a stored tax ID is only rechecked when it changes', () {
    const field = RecordField(
      'taxId',
      'Mã số thuế',
      validator: validateCompanyTax,
      checkUnchanged: false,
    );
    expect(field.check('0123456789', '0123456789'), isNull);
    expect(field.check('0123456788', '0123456789'), isNotNull);
    expect(field.check('', ''), isNotNull);
  });
}
