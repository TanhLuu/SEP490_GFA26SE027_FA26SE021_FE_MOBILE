import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/membership_repository.dart';

class AssociationProfileCubit extends LoadCubit<AssociationProfile> {
  AssociationProfileCubit(MembershipRepository repository, String tenant)
    : super(() => repository.readAssociationProfile(tenant));
}
