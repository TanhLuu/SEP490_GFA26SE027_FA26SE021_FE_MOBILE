import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/presentation/bloc/community_cubits.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../helpers/fakes.dart';

const first = CommunityAssociation(
  tenantId: '11111111-1111-4111-8111-111111111111',
  name: 'Hiệp hội A',
  membershipStatus: 'ACTIVE',
);
const second = CommunityAssociation(
  tenantId: '22222222-2222-4222-8222-222222222222',
  name: 'Hiệp hội B',
  membershipStatus: 'ACTIVE',
);

void main() {
  test(
    'selection survives refresh and never accepts an association outside own memberships',
    () async {
      final repository = FakeCommunityRepository(values: [first, second]);
      final cubit = CommunityScopeCubit(repository, 'own-company');
      await cubit.load();
      cubit.select(second.tenantId);
      await cubit.load();
      expect(cubit.state.current?.tenantId, second.tenantId);
      cubit.select('another-company-association');
      expect(cubit.state.current?.tenantId, second.tenantId);
      repository.values = [first];
      await cubit.load();
      expect(cubit.state.current?.tenantId, first.tenantId);
      await cubit.close();
    },
  );
}
