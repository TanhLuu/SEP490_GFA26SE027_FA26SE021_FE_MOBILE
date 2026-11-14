import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/as_failure.dart';
import '../../../../core/bloc/load_cubit.dart';
import '../../domain/membership_repository.dart';

/// Resolves the association's fee destination; a failed lookup keeps the list fallback.
class MembershipNavigationCubit extends Cubit<LoadState<String>> {
  MembershipNavigationCubit(this.repository, this.companyId) : super(const LoadState());
  final MembershipRepository repository;
  final String companyId;

  Future<String?> find(String tenantId) async {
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
  }
}
