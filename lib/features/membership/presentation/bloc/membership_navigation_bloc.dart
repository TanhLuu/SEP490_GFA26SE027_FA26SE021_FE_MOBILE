export '../../../../core/bloc/bloc_reply.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/as_failure.dart';
import '../../../../core/bloc/load_bloc.dart';
import '../../domain/membership_repository.dart';

part 'membership_navigation_event.dart';

/// Resolves the association's fee destination; a failed lookup keeps the list fallback.
class MembershipNavigationBloc extends Bloc<MembershipNavigationEvent, LoadState<String>> {
  MembershipNavigationBloc(this.repository, this.companyId) : super(const LoadState()) {
    on<MembershipNavigationFindRequested>(_onFind);
  }
  final MembershipRepository repository;
  final String companyId;

  Future<void> _onFind(MembershipNavigationFindRequested event, Emitter<LoadState<String>> emit) {
    final MembershipNavigationFindRequested(:tenantId) = event;
    return event.settle(() async {
      try {
        final page = await repository.entries(companyId, 1);
        String? id;
        for (final row in page.items) {
          if (row.tenantId == tenantId) id = row.membershipId;
        }
        if (!isClosed) emit(LoadState(data: id, loading: false));
        return id;
      } catch (error) {
        if (!isClosed) emit(LoadState(loading: false, failure: asFailure(error)));
        return null;
      }
    });
  }
}
