import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/membership/domain/membership_repository.dart';
import 'package:bizconnect_mobile/features/membership/presentation/bloc/membership_navigation_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repository implements MembershipRepository {
  bool fail = false;
  @override
  Future<MembershipResultPage<MembershipRecord>> entries(
    String company,
    int page, {
    bool applications = false,
    bool invitations = false,
  }) async {
    if (fail) throw const AppFailure(FailureCategory.network);
    return const MembershipResultPage(
      [
        MembershipRecord(tenantId: 'other', membershipId: 'ignored'),
        MembershipRecord(tenantId: 'tenant', membershipId: 'member'),
      ],
      1,
      2,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('Fee navigation uses the membership of the association in view', () async {
    final cubit = MembershipNavigationCubit(_Repository(), 'company');
    addTearDown(cubit.close);
    expect(await cubit.find('tenant'), 'member');
    expect(cubit.state.data, 'member');
  });
  test('Lookup failure retains the navigation fallback and exposes its failure', () async {
    final cubit = MembershipNavigationCubit(_Repository()..fail = true, 'company');
    addTearDown(cubit.close);
    expect(await cubit.find('tenant'), isNull);
    expect(cubit.state.failure?.category, FailureCategory.network);
  });
}
