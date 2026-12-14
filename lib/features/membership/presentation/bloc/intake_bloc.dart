import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../domain/membership_repository.dart';

part 'intake_event.dart';

final class IntakeState {
  const IntakeState({
    this.options,
    this.tenant = '',
    this.busy = false,
    this.uncertain = false,
    this.failure,
    this.createdId,
    this.createdExpiresAt,
  });
  final MembershipOptions? options;
  final String tenant;
  final bool busy, uncertain;
  final AppFailure? failure;
  final String? createdId;

  /// Review deadline of the request just sent, shown in the confirmation.
  final String? createdExpiresAt;
}

class IntakeBloc extends Bloc<IntakeEvent, IntakeState> {
  IntakeBloc(this.repository, this.companyId) : super(const IntakeState()) {
    on<IntakeClearRequested>(_onClear);
    on<IntakeLookupRequested>(_onLookup);
    on<IntakeCreateRequested>(_onCreate);
  }
  final MembershipRepository repository;
  final String companyId;
  void _onClear(IntakeClearRequested event, Emitter<IntakeState> emit) {
    if (!state.busy && !state.uncertain) emit(const IntakeState());
  }

  Future<void> _onLookup(IntakeLookupRequested event, Emitter<IntakeState> emit) async {
    final IntakeLookupRequested(:id) = event;
    if (state.busy || state.uncertain) return;
    if (!isReference(id)) {
      emit(const IntakeState(failure: AppFailure(FailureCategory.validation)));
      return;
    }
    emit(IntakeState(tenant: id, busy: true));
    try {
      final options = await repository.packageOptions(companyId, id);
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

  Future<void> _onCreate(IntakeCreateRequested event, Emitter<IntakeState> emit) async {
    if (state.busy || state.uncertain || state.options == null) return;
    final old = state;
    emit(IntakeState(options: old.options, tenant: old.tenant, busy: true));
    try {
      final view = await repository.startApplication(companyId, old.tenant);
      if (!isClosed) {
        emit(
          IntakeState(
            options: old.options,
            tenant: old.tenant,
            createdId: view.application.applicationId,
            createdExpiresAt: view.application.expiresAt,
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
