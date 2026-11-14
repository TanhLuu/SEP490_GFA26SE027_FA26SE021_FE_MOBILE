import '../../../../core/auth/auth_models.dart';
import '../../../../core/auth/session_gateway.dart';
import '../../domain/auth_repository.dart';
import '../../domain/auth_validators.dart';
import 'submission_cubit.dart';

/// What a login or MFA step resolved to.
sealed class SignInOutcome {
  const SignInOutcome();
}

final class SignedIn extends SignInOutcome {
  const SignedIn(this.session);
  final SessionContext session;
}

final class InitialPasswordRequired extends SignInOutcome {
  const InitialPasswordRequired(this.challenge);
  final LoginNeedsInitialPassword challenge;
}

final class MfaRequired extends SignInOutcome {
  const MfaRequired(this.challenge);
  final MfaChallenge challenge;
}

/// IAM requires TOTP enrollment first. Mobile does not enroll factors, so the user completes it on
/// BizConnect Web. No session exists and no role is inferred from this answer.
final class MfaEnrollmentOnWeb extends SignInOutcome {
  const MfaEnrollmentOnWeb();
}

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

class MfaCubit extends SubmissionCubit<SignInOutcome> {
  MfaCubit({required this._repository, required this._session});

  final AuthRepository _repository;
  final SessionGateway _session;

  Future<void> verifyCode(MfaChallenge challenge, String code) => run(
    () async => SignedIn(
      await _session.establish(
        await _repository.verifyMfaCode(challengeToken: challenge.challengeToken, code: code),
      ),
    ),
  );

  Future<void> verifyRecoveryCode(MfaChallenge challenge, String recoveryCode) => run(
    () async => SignedIn(
      await _session.establish(
        await _repository.verifyRecoveryCode(
          challengeToken: challenge.challengeToken,
          recoveryCode: recoveryCode,
        ),
      ),
    ),
  );
}

class RegistrationCubit extends SubmissionCubit<String> {
  RegistrationCubit(this._repository);
  final AuthRepository _repository;

  /// Resolves to the normalized email the verification instructions were sent to.
  Future<void> submit({
    required String displayName,
    required String email,
    required String phone,
    required String password,
  }) => run(() async {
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
