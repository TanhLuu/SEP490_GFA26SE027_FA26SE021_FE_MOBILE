import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/auth/session_gateway.dart';
import '../../domain/auth_repository.dart';
import '../../domain/auth_validators.dart';
import 'sign_in_outcome.dart';
import '../../../../core/bloc/submission_bloc.dart';

part 'login_event.dart';

class LoginBloc extends SubmissionBloc<LoginEvent, SignInOutcome> {
  LoginBloc({required this._repository, required this._session}) {
    on<LoginSubmitted>(_onSubmit);
    on<LoginResetRequested>((event, emit) {
      if (!state.isSubmitting) emit(const SubmissionState.idle());
    });
  }

  final AuthRepository _repository;
  final SessionGateway _session;

  Future<void> _onSubmit(LoginSubmitted event, Emitter<SubmissionState<SignInOutcome>> emit) {
    final LoginSubmitted(:email, :password) = event;
    return run(emit, () async {
      final result = await _repository.login(
        email: AuthValidators.normalizeEmail(email),
        password: password,
      );
      return switch (result) {
        LoginSucceeded(:final tokens) => SignedIn(await _session.establish(tokens)),
        LoginNeedsInitialPassword() => InitialPasswordRequired(result),
        LoginNeedsMfa(:final challenge) => MfaRequired(challenge),
        LoginNeedsMfaEnrollment() => const MfaEnrollmentOnWeb(),
      };
    });
  }
}
