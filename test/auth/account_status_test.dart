import 'package:bizconnect_mobile/core/auth/auth_models.dart';
import 'package:bizconnect_mobile/features/account/presentation/widgets/account_summary_card.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('locked accounts parse as suspended and display the unified state', () {
    final account = AuthAccount.fromJson({
      'accountId': 'locked-owner',
      'email': 'owner@example.test',
      'status': 'SUSPENDED',
      'emailVerifiedAt': null,
    });

    expect(account.status, AccountStatus.suspended);
    expect(accountStatusLabels[account.status], 'Đã khóa');
    expect(account.emailVerifiedAt, isNull);
  });

  test('an unsupported account state never becomes an active account', () {
    expect(AccountStatus.parse('UNSUPPORTED'), AccountStatus.unknown);
    expect(AccountStatus.parse(null), AccountStatus.unknown);
  });
}
