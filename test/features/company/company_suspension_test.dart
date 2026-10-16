import 'package:bizconnect_mobile/features/company/presentation/bloc/company_cubit.dart';
import 'package:bizconnect_mobile/features/company/presentation/widgets/company_standing.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a suspended company stays readable but offers no profile changes', () {
    const suspended = CompanyState(
      profile: {
        'company': {'status': 'SUSPENDED', 'statusReason': 'Hồ sơ sai sự thật', 'version': 3},
        'industries': [],
      },
    );
    expect(suspended.suspended, isTrue);
    expect(suspended.writable, isFalse);
    const active = CompanyState(
      profile: {
        'company': {'status': 'ACTIVE', 'version': 3},
        'industries': [],
      },
    );
    expect(active.suspended, isFalse);
    expect(active.writable, isTrue);
  });

  test('the suspension message names the reason only when the platform gave one', () {
    expect(suspensionMessage('Hồ sơ sai sự thật'), contains('với lý do: Hồ sơ sai sự thật'));
    expect(suspensionMessage(''), isNot(contains('với lý do')));
  });
}
