import '../../../core/auth/auth_models.dart';

/// Outcome of `POST /api/auth/login`: IAM answers with a token pair or an MFA challenge.
sealed class LoginResult {
  const LoginResult();
}

class LoginSucceeded extends LoginResult {
  const LoginSucceeded(this.tokens);
  final TokenPair tokens;
}

/// Purpose-bound pending challenge; never an access token or authenticated session.
class LoginNeedsInitialPassword extends LoginResult {
  const LoginNeedsInitialPassword(this.challengeToken, this.expiresAt);
  final String challengeToken;
  final DateTime expiresAt;
  @override
  String toString() => 'LoginNeedsInitialPassword';
}

class LoginNeedsMfa extends LoginResult {
  const LoginNeedsMfa(this.challenge);
  final MfaChallenge challenge;
}

/// IAM requires TOTP enrollment first. IAM only mandates this for SUPER_ADMIN / ASSOCIATION_ADMIN,
/// whose product surfaces are Web-only, so mobile does not perform enrollment.
class LoginNeedsMfaEnrollment extends LoginResult {
  const LoginNeedsMfaEnrollment();
}

/// Fields of IAM `RegisterRequest`. Password confirmation is a client-only check.
class RegistrationRequest {
  const RegistrationRequest({
    required this.email,
    required this.password,
    required this.displayName,
    this.phone,
  });

  final String email;
  final String password;
  final String displayName;
  final String? phone;

  @override
  String toString() => 'RegistrationRequest(email: $email)';
}

/// Anonymous IAM authentication and account-lifecycle operations.
abstract interface class AuthRepository {
  Future<LoginResult> login({required String email, required String password});
  Future<TokenPair> verifyMfaCode({required String challengeToken, required String code});
  Future<TokenPair> verifyRecoveryCode({
    required String challengeToken,
    required String recoveryCode,
  });
  Future<void> completeInitialPassword({
    required String challengeToken,
    required String newPassword,
  });
  Future<void> register(RegistrationRequest request);

  /// Activates the account with the 6-digit code emailed at registration (or resent).
  Future<void> verifyEmail(String email, String code);
  Future<void> resendVerification(String email);
  Future<void> forgotPassword(String email);

  /// Replaces the password with the 6-digit code from the reset email.
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  });
}
