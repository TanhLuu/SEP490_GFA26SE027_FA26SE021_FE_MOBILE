import '../../../../core/bloc/load_bloc.dart';
import '../../domain/membership_repository.dart';

class AssociationProfileBloc extends LoadBloc<AssociationProfile> {
  AssociationProfileBloc(MembershipRepository repository, String tenant)
    : super(() => repository.readAssociationProfile(tenant));
}
