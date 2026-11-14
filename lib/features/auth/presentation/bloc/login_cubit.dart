import '../../../../core/auth/session_gateway.dart';
import '../../domain/auth_repository.dart';
import '../../domain/auth_validators.dart';
import 'sign_in_outcome.dart';
import 'submission_cubit.dart';

class LoginCubit extends SubmissionCubit<SignInOutcome> {
  LoginCubit({required this._repository, required this._session});

  final AuthRepository _repository;
  final SessionGateway _session;

  Future<void> submit({required String email, required String password}) => run(() async {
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
