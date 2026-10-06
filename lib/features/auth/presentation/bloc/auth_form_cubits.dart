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
  const SignedIn(this.account);
  final AuthAccount account;
}

final class MfaRequired extends SignInOutcome {
  const MfaRequired(this.challenge);
  final MfaChallenge challenge;
}

/// Admin account (Web-only product surface); no mobile session was kept.
final class WebOnlyAccount extends SignInOutcome {
  const WebOnlyAccount();
}

SignInOutcome _fromSession(SessionOutcome outcome) => switch (outcome) {
  SessionReady(:final account) => SignedIn(account),
  SessionWebOnly() => const WebOnlyAccount(),
};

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
      LoginSucceeded(:final tokens) => _fromSession(await _session.establish(tokens)),
      LoginNeedsMfa(:final challenge) => MfaRequired(challenge),
      LoginNeedsMfaEnrollment() => const WebOnlyAccount(),
    };
  });
}

class MfaCubit extends SubmissionCubit<SignInOutcome> {
  MfaCubit({required this._repository, required this._session});

  final AuthRepository _repository;
  final SessionGateway _session;

  Future<void> verifyCode(MfaChallenge challenge, String code) => run(
    () async => _fromSession(
      await _session.establish(
        await _repository.verifyMfaCode(challengeToken: challenge.challengeToken, code: code),
      ),
    ),
  );

  Future<void> verifyRecoveryCode(MfaChallenge challenge, String recoveryCode) => run(
    () async => _fromSession(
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

  Future<void> verifyEmail(String token) => run(() => _repository.verifyEmail(token.trim()));

  Future<void> resendVerification(String email) =>
      run(() => _repository.resendVerification(AuthValidators.normalizeEmail(email)));

  Future<void> forgotPassword(String email) =>
      run(() => _repository.forgotPassword(AuthValidators.normalizeEmail(email)));

  Future<void> resetPassword({required String token, required String newPassword}) =>
      run(() => _repository.resetPassword(token: token.trim(), newPassword: newPassword));
}
