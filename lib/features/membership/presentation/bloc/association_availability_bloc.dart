import '../../../../core/bloc/load_bloc.dart';
import '../../domain/membership_repository.dart';

class AssociationAvailabilityBloc extends LoadBloc<AssociationAvailability> {
  AssociationAvailabilityBloc(MembershipRepository repository, String tenant)
    : super(() => repository.readAssociationAvailability(tenant));
}
