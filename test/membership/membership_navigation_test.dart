import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/membership/domain/membership_repository.dart';
import 'package:bizconnect_mobile/features/membership/presentation/bloc/membership_navigation_bloc.dart';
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
    final bloc = MembershipNavigationBloc(_Repository(), 'company');
    addTearDown(bloc.close);
    expect(await bloc.ask(MembershipNavigationFindRequested('tenant')), 'member');
    expect(bloc.state.data, 'member');
  });
  test('Lookup failure retains the navigation fallback and exposes its failure', () async {
    final bloc = MembershipNavigationBloc(_Repository()..fail = true, 'company');
    addTearDown(bloc.close);
    expect(await bloc.ask(MembershipNavigationFindRequested('tenant')), isNull);
    expect(bloc.state.failure?.category, FailureCategory.network);
  });
}
