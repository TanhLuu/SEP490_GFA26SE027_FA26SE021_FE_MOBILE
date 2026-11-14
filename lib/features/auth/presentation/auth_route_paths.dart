/// Route locations owned by the auth feature (registered in lib/app/router).
abstract final class AuthRoutePaths {
  static const splash = '/';
  static const login = '/login';

  /// Kept for old links; the router redirects visitors to login.
  static const welcome = '/welcome';
  static const mfa = '/login/mfa';
  static const register = '/register';
  static const verifyEmail = '/verify-email';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';

  /// Authenticated, but the account's role is served on BizConnect Web only.
  static const webOnly = '/web-only';

  /// Authenticated, but IAM cannot resolve the application context yet.
  static const accessUnavailable = '/access-unavailable';

  /// Reachable without a session.
  static const signedOut = {login, register, verifyEmail, forgotPassword, resetPassword};
}

/// One-shot notice passed to the login screen as route `extra` after another flow completes.
enum LoginNotice { registered, emailVerified, passwordReset }
