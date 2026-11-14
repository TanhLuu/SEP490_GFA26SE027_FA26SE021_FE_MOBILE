import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/membership_repository.dart';

class AssociationAvailabilityCubit extends LoadCubit<AssociationAvailability> {
  AssociationAvailabilityCubit(MembershipRepository repository, String tenant)
    : super(() => repository.readAssociationAvailability(tenant));
}
