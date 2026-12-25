import '../../domain/membership_repository.dart';
import 'association_branding_bloc.dart';
import 'association_branding_cache.dart';

class AssociationColorBloc extends AssociationBrandingBloc<String?> {
  AssociationColorBloc(MembershipRepository? repository, String tenant)
    : super(
        () => AssociationBrandingCache.color(repository, tenant),
        AssociationBrandingCache.knownColors[tenant],
      );
}
