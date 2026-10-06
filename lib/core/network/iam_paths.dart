/// IAM routes behind the API Gateway (`gateway/ocelot.json`: `/iam/{everything}`).
abstract final class IamPaths {
  static const _prefix = '/iam/api';

  static const register = '$_prefix/auth/register';
  static const verifyEmail = '$_prefix/auth/verify-email';
  static const resendVerification = '$_prefix/auth/resend-verification';
  static const forgotPassword = '$_prefix/auth/forgot-password';
  static const resetPassword = '$_prefix/auth/reset-password';
  static const login = '$_prefix/auth/login';
  static const refresh = '$_prefix/auth/refresh';
  static const logout = '$_prefix/auth/logout';
  static const logoutAll = '$_prefix/auth/logout-all';
  static const mfaVerify = '$_prefix/auth/mfa/verify';
  static const mfaRecovery = '$_prefix/auth/mfa/recovery';
  static const myAccount = '$_prefix/accounts/me';
  static const myPermissions = '$_prefix/accounts/me/permissions';
}
