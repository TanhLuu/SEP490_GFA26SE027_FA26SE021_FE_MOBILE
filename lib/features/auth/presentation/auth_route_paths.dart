/// Route locations owned by the auth feature (registered in lib/app/router).
abstract final class AuthRoutePaths {
  static const splash = '/';
  static const login = '/login';
  static const mfa = '/login/mfa';
  static const register = '/register';
  static const verifyEmail = '/verify-email';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';

  /// Reachable without a session.
  static const signedOut = {login, register, verifyEmail, forgotPassword, resetPassword};
}

/// One-shot notice passed to the login screen as route `extra` after another flow completes.
enum LoginNotice { registered, emailVerified, passwordReset }
