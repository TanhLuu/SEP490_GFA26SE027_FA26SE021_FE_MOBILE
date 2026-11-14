import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/membership_repository.dart';
import '../../data/association_branding_cache.dart';

class AssociationColorCubit extends LoadCubit<String?> {
  AssociationColorCubit(MembershipRepository? repository, String tenant)
    : super(() => AssociationBrandingCache.color(repository, tenant));
}
