import '../../../../core/bloc/submission_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/account_repository.dart';

part 'change_password_event.dart';

class ChangePasswordBloc extends SubmissionBloc<ChangePasswordEvent, void> {
  ChangePasswordBloc(this._repository) {
    on<ChangePasswordSubmitted>(_onSubmit);
  }
  final AccountRepository _repository;

  Future<void> _onSubmit(ChangePasswordSubmitted event, Emitter<SubmissionState<void>> emit) {
    final ChangePasswordSubmitted(:currentPassword, :newPassword) = event;
    return run(
      emit,
      () => _repository.changePassword(currentPassword: currentPassword, newPassword: newPassword),
    );
  }
}
