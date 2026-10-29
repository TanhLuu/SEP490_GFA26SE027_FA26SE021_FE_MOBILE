import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/network/json_readers.dart';
import 'package:bizconnect_mobile/features/membership/data/membership_repository.dart';
import 'package:bizconnect_mobile/features/membership/presentation/bloc/membership_cubits.dart';

class FakeMemberships implements MembershipRepository {
  int responds = 0;
  bool fail = false;
  @override
  Future<ResultPage> invitations(String companyId, int page) async => const ResultPage(
    [
      {'invitationId': 'invite-a', 'status': 'PENDING'},
    ],
    1,
    1,
  );
  @override
  Future<Json> respondInvitation(String companyId, String id, bool accept) async {
    responds++;
    if (fail) throw const AppFailure(FailureCategory.conflict);
    return {
      'application': {
        'application': {'applicationId': 'application-a'},
      },
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FakeMemberships repository;
  late MembershipListCubit cubit;
  setUp(() {
    repository = FakeMemberships();
    cubit = MembershipListCubit(repository, 'company-a', invitations: true);
  });
  tearDown(() => cubit.close());
  test(
    'MOB-MEMBER-001 [N] invitation acceptance opens application tracking rather than claiming membership activation',
    () async {
      await cubit.load();
      await cubit.respond('invite-a', true);
      expect(cubit.state.acceptedApplicationId, 'application-a');
      expect(cubit.state.reloadRequired, isTrue);
      expect(cubit.state.rows.single['status'], 'PENDING');
    },
  );
  test('MOB-MEMBER-002 [A] repeated acceptance requires reloading authoritative state', () async {
    await cubit.load();
    await cubit.respond('invite-a', true);
    await cubit.respond('invite-a', true);
    expect(repository.responds, 1);
  });
  test('MOB-MEMBER-003 [A] conflict preserves invitation and requires refresh', () async {
    await cubit.load();
    repository.fail = true;
    await cubit.respond('invite-a', true);
    expect(cubit.state.failure!.category, FailureCategory.conflict);
    expect(cubit.state.rows, hasLength(1));
    expect(cubit.state.reloadRequired, isTrue);
  });
}
