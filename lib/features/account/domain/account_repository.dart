import '../../../core/auth/auth_models.dart';
import 'account_models.dart';

/// Authenticated self-service operations on the signed-in account (IAM `/api/accounts/me/*`).
/// Account-level only: nothing here depends on tenant, company or role resolution.
abstract interface class AccountRepository {
  Future<AuthAccount> updateProfile({required String displayName, String? phone});

  /// IAM revokes every session of the account on success.
  Future<void> changePassword({required String currentPassword, required String newPassword});

  Future<List<AccountSession>> sessions();
  Future<void> revokeSession(String sessionId);

  Future<List<AccountDevice>> devices();
  Future<void> revokeDevice(String deviceId);

  Future<MfaStatus> mfaStatus();
  Future<TotpSetup> setupTotp({required String currentPassword});

  /// IAM revokes every session of the account when TOTP is enabled.
  Future<RecoveryCodes> confirmTotp({required String factorId, required String code});

  /// Replace an enabled authenticator; IAM requires password and recent MFA.
  Future<TotpSetup> resetTotp({required String currentPassword});

  /// Old factor remains active until confirmation; success revokes every session.
  Future<RecoveryCodes> confirmTotpReset({required String factorId, required String code});

  /// Requires a recent MFA verification ([reverifyMfa]); IAM revokes every session on success.
  Future<void> disableTotp({required String currentPassword});

  /// Requires a recent MFA verification ([reverifyMfa]).
  Future<RecoveryCodes> regenerateRecoveryCodes({required String currentPassword});

  /// Marks the current session as recently MFA-verified with a TOTP code.
  Future<void> reverifyMfa({required String code});
}
