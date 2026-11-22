import '../../../../core/bloc/submission_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/auth/auth_models.dart';

import '../../domain/account_repository.dart';

part 'profile_event.dart';

class ProfileBloc extends SubmissionBloc<ProfileEvent, AuthAccount> {
  ProfileBloc(this._repository) {
    on<ProfileSaveRequested>(_onSave);
  }
  final AccountRepository _repository;

  Future<void> _onSave(ProfileSaveRequested event, Emitter<SubmissionState<AuthAccount>> emit) {
    final ProfileSaveRequested(:displayName, :phone) = event;
    final trimmedPhone = phone.trim();
    return run(
      emit,
      () => _repository.updateProfile(
        displayName: displayName.trim(),
        phone: trimmedPhone.isEmpty ? null : trimmedPhone,
      ),
    );
  }
}
