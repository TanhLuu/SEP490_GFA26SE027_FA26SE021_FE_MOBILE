import '../../../../core/bloc/load_bloc.dart';
import '../../domain/membership_repository.dart';
import 'association_branding_cache.dart';

class AssociationColorBloc extends LoadBloc<String?> {
  AssociationColorBloc(MembershipRepository? repository, String tenant)
    : super(() => AssociationBrandingCache.color(repository, tenant));
}
