import 'dart:typed_data';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/membership_repository.dart';
import '../../data/association_branding_cache.dart';

class AssociationLogoCubit extends LoadCubit<Uint8List?> {
  AssociationLogoCubit(MembershipRepository? repository, String tenant)
    : super(() => AssociationBrandingCache.logo(repository, tenant));
}
