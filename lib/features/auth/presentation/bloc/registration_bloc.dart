import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/auth_repository.dart';
import '../../domain/auth_validators.dart';
import '../../../../core/bloc/submission_bloc.dart';

part 'registration_event.dart';

class RegistrationBloc extends SubmissionBloc<RegistrationEvent, String> {
  RegistrationBloc(this._repository) {
    on<RegistrationSubmitted>(_onSubmit);
  }
  final AuthRepository _repository;

  Future<void> _onSubmit(RegistrationSubmitted event, Emitter<SubmissionState<String>> emit) {
    final RegistrationSubmitted(:displayName, :email, :phone, :password) = event;
    return run(emit, () async {
      final normalizedEmail = AuthValidators.normalizeEmail(email);
      final trimmedPhone = phone.trim();
      await _repository.register(
        RegistrationRequest(
          email: normalizedEmail,
          password: password,
          displayName: displayName.trim(),
          phone: trimmedPhone.isEmpty ? null : trimmedPhone,
        ),
      );
      return normalizedEmail;
    });
  }
}
