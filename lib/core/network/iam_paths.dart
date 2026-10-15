/// IAM routes behind the API Gateway (`gateway/ocelot.json`: `/iam/{everything}`).
abstract final class IamPaths {
  static const _prefix = '/iam/api';

  static const register = '$_prefix/auth/register';
  static const verifyEmail = '$_prefix/auth/verify-email';
  static const resendVerification = '$_prefix/auth/resend-verification';
  static const forgotPassword = '$_prefix/auth/forgot-password';
  static const resetPassword = '$_prefix/auth/reset-password';
  static const login = '$_prefix/auth/login';
  static const initialPassword = '$_prefix/auth/initial-password';
  static const refresh = '$_prefix/auth/refresh';
  static const logout = '$_prefix/auth/logout';
  static const logoutAll = '$_prefix/auth/logout-all';
  static const mfaVerify = '$_prefix/auth/mfa/verify';
  static const mfaRecovery = '$_prefix/auth/mfa/recovery';
  static const myAccount = '$_prefix/accounts/me';
  static const myPermissions = '$_prefix/accounts/me/permissions';

  /// Self-only Company discovery: 200 with the owner's COMPANY effective permissions, 204 if none.
  static const myCompanyAccess = '$_prefix/accounts/me/company-access';

  // Account self-service (IAM MeController / MyMfaController).
  static const changePassword = '$_prefix/accounts/me/change-password';
  static const mySessions = '$_prefix/accounts/me/sessions';
  static const myDevices = '$_prefix/accounts/me/devices';
  static const myMfa = '$_prefix/accounts/me/mfa';
  static const myTotpSetup = '$_prefix/accounts/me/mfa/totp/setup';
  static const myTotpConfirm = '$_prefix/accounts/me/mfa/totp/confirm';
  static const myTotpReset = '$_prefix/accounts/me/mfa/totp/reset';
  static const myTotpResetConfirm = '$_prefix/accounts/me/mfa/totp/reset/confirm';
  static const myTotp = '$_prefix/accounts/me/mfa/totp';
  static const myRecoveryCodesRegenerate = '$_prefix/accounts/me/mfa/recovery-codes/regenerate';
  static const myMfaReverify = '$_prefix/accounts/me/mfa/reverify';

  static String mySession(String id) => '$mySessions/$id';
  static String myDevice(String id) => '$myDevices/$id';
}
