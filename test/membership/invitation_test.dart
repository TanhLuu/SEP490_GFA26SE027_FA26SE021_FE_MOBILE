import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';

import 'package:bizconnect_mobile/features/membership/data/membership_repository.dart';
import 'package:bizconnect_mobile/features/membership/presentation/bloc/membership_blocs.dart';

class FakeMemberships implements MembershipRepository {
  int responds = 0;
  bool fail = false;
  @override
  Future<MembershipResultPage<MembershipRecord>> entries(
    String companyId,
    int page, {
    bool applications = false,
    bool invitations = false,
  }) async => const MembershipResultPage(
    [MembershipRecord(invitationId: 'invite-a', status: 'PENDING')],
    1,
    1,
  );
  @override
  Future<String?> answerInvitation(String companyId, String id, bool accept) async {
    responds++;
    if (fail) throw const AppFailure(FailureCategory.conflict);
    return 'application-a';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FakeMemberships repository;
  late MembershipListBloc bloc;
  setUp(() {
    repository = FakeMemberships();
    bloc = MembershipListBloc(repository, 'company-a', invitations: true);
  });
  tearDown(() => bloc.close());
  test(
    'MOB-MEMBER-001 [N] invitation acceptance opens application tracking rather than claiming membership activation',
    () async {
      bloc.add(MembershipListLoadRequested());
      await pumpEventQueue();
      bloc.add(MembershipListRespondRequested('invite-a', true));
      await pumpEventQueue();
      expect(bloc.state.acceptedApplicationId, 'application-a');
      expect(bloc.state.reloadRequired, isTrue);
      expect(bloc.state.rows.single.status, 'PENDING');
    },
  );
  test('MOB-MEMBER-002 [A] repeated acceptance requires reloading authoritative state', () async {
    bloc.add(MembershipListLoadRequested());
    await pumpEventQueue();
    bloc.add(MembershipListRespondRequested('invite-a', true));
    await pumpEventQueue();
    bloc.add(MembershipListRespondRequested('invite-a', true));
    await pumpEventQueue();
    expect(repository.responds, 1);
  });
  test('MOB-MEMBER-003 [A] conflict preserves invitation and requires refresh', () async {
    bloc.add(MembershipListLoadRequested());
    await pumpEventQueue();
    repository.fail = true;
    bloc.add(MembershipListRespondRequested('invite-a', true));
    await pumpEventQueue();
    expect(bloc.state.failure!.category, FailureCategory.conflict);
    expect(bloc.state.rows, hasLength(1));
    expect(bloc.state.reloadRequired, isTrue);
  });
}
