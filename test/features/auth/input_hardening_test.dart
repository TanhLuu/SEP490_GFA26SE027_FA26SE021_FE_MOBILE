import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/features/auth/domain/auth_validators.dart';

void main() {
  for (final phone in [
    'abc',
    '9012345678',
    '090123456',
    '09012345678',
    '+84901234567',
    '090 1234567',
    '０９０１２３４５６７',
  ]) {
    test(
      'rejects invalid optional phone $phone',
      () => expect(AuthValidators.phone(phone), isNotNull),
    );
  }
  test('optional phones and Vietnamese names stay valid', () {
    expect(AuthValidators.phone(''), isNull);
    expect(AuthValidators.phone(' 0901234567 '), isNull);
    expect(AuthValidators.displayName('Đặng Văn A'), isNull);
    expect(AuthValidators.displayName('Name\nHidden'), isNotNull);
  });
}
