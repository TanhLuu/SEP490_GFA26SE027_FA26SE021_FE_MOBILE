import 'dart:typed_data';

import '../../domain/membership_repository.dart';
import 'association_branding_bloc.dart';
import 'association_branding_cache.dart';

class AssociationLogoBloc extends AssociationBrandingBloc<Uint8List?> {
  AssociationLogoBloc(MembershipRepository? repository, String tenant)
    : super(
        () => AssociationBrandingCache.logo(repository, tenant),
        AssociationBrandingCache.knownLogos[tenant],
      );
}
