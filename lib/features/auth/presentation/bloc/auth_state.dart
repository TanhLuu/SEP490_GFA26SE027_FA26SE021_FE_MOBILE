part of 'auth_bloc.dart';

enum AuthStatus { unknown, unauthenticated, mfaChallenge, authenticated }

/// Why the user is signed out; drives an informational notice on the login screen.
enum SignedOutNotice { signedOut, sessionExpired }

final class AuthState {
  const AuthState._(this.status, {this.account, this.challenge, this.notice});

  const AuthState.unknown() : this._(AuthStatus.unknown);

  const AuthState.unauthenticated([SignedOutNotice? notice])
    : this._(AuthStatus.unauthenticated, notice: notice);

  const AuthState.mfaChallenge(MfaChallenge challenge)
    : this._(AuthStatus.mfaChallenge, challenge: challenge);

  const AuthState.authenticated(AuthAccount account)
    : this._(AuthStatus.authenticated, account: account);

  final AuthStatus status;
  final AuthAccount? account;
  final MfaChallenge? challenge;
  final SignedOutNotice? notice;
}
