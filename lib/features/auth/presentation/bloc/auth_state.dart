part of 'auth_bloc.dart';

enum AuthStatus { unknown, unauthenticated, mfaChallenge, authenticated }

/// Why the user is signed out; drives an informational notice on the login screen.
enum SignedOutNotice { signedOut, sessionExpired, securityChanged }

final class AuthState {
  const AuthState._(this.status, {this.account, this.access, this.challenge, this.notice});

  const AuthState.unknown() : this._(AuthStatus.unknown);

  const AuthState.unauthenticated([SignedOutNotice? notice])
    : this._(AuthStatus.unauthenticated, notice: notice);

  const AuthState.mfaChallenge(MfaChallenge challenge)
    : this._(AuthStatus.mfaChallenge, challenge: challenge);

  AuthState.authenticated(SessionContext session)
    : this._(AuthStatus.authenticated, account: session.account, access: session.access);

  final AuthStatus status;
  final AuthAccount? account;

  /// IAM-resolved application context; null unless authenticated.
  final AccessContext? access;
  final MfaChallenge? challenge;
  final SignedOutNotice? notice;

  /// Same authenticated state with a refreshed profile.
  AuthState withAccount(AuthAccount updated) =>
      AuthState._(status, account: updated, access: access, challenge: challenge, notice: notice);
}
