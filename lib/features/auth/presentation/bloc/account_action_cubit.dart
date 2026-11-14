import '../../domain/auth_repository.dart';
import '../../domain/auth_validators.dart';
import 'submission_cubit.dart';

/// Runs one anonymous IAM action (verify email, resend, forgot or reset password).
class AccountActionCubit extends SubmissionCubit<void> {
  AccountActionCubit(this._repository);
  final AuthRepository _repository;

  Future<void> completeInitialPassword({
    required String challengeToken,
    required String newPassword,
  }) => run(
    () => _repository.completeInitialPassword(
      challengeToken: challengeToken,
      newPassword: newPassword,
    ),
  );

  Future<void> verifyEmail(String email, String code) =>
      run(() => _repository.verifyEmail(AuthValidators.normalizeEmail(email), code.trim()));

  Future<void> resendVerification(String email) =>
      run(() => _repository.resendVerification(AuthValidators.normalizeEmail(email)));

  Future<void> forgotPassword(String email) =>
      run(() => _repository.forgotPassword(AuthValidators.normalizeEmail(email)));

  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) => run(
    () => _repository.resetPassword(
      email: AuthValidators.normalizeEmail(email),
      code: code.trim(),
      newPassword: newPassword,
    ),
  );
}
