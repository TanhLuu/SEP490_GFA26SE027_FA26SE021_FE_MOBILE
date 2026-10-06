import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../data/membership_repository.dart';

final class IntakeState {
  const IntakeState({
    this.options,
    this.tenant = '',
    this.busy = false,
    this.uncertain = false,
    this.failure,
    this.createdId,
  });
  final Json? options;
  final String tenant;
  final bool busy, uncertain;
  final AppFailure? failure;
  final String? createdId;
}

class IntakeCubit extends Cubit<IntakeState> {
  IntakeCubit(this.repository, this.companyId) : super(const IntakeState());
  final MembershipRepository repository;
  final String companyId;
  void clear() {
    if (!state.busy && !state.uncertain) emit(const IntakeState());
  }

  Future<void> lookup(String id) async {
    if (state.busy || state.uncertain) return;
    if (!isReference(id)) {
      emit(const IntakeState(failure: AppFailure(FailureCategory.validation)));
      return;
    }
    emit(IntakeState(tenant: id, busy: true));
    try {
      final options = await repository.options(companyId, id);
      if (!isClosed) emit(IntakeState(options: options, tenant: id));
    } catch (error) {
      if (!isClosed) {
        emit(
          IntakeState(
            tenant: id,
            failure: error is AppFailure ? error : const AppFailure(FailureCategory.unexpected),
          ),
        );
      }
    }
  }

  Future<void> create(String? tier) async {
    if (state.busy || state.uncertain || state.options == null) return;
    final old = state;
    emit(IntakeState(options: old.options, tenant: old.tenant, busy: true));
    try {
      final view = await repository.createApplication(companyId, old.tenant, tier);
      if (!isClosed) {
        emit(
          IntakeState(
            options: old.options,
            tenant: old.tenant,
            createdId: textOf(jsonObject(view['application']), 'applicationId'),
          ),
        );
      }
    } catch (error) {
      final failure = error is AppFailure ? error : const AppFailure(FailureCategory.unexpected);
      if (!isClosed) {
        emit(
          IntakeState(
            options: old.options,
            tenant: old.tenant,
            failure: failure,
            uncertain:
                failure.category == FailureCategory.network ||
                failure.category == FailureCategory.server,
          ),
        );
      }
    }
  }
}
