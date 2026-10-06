part of 'auth_bloc.dart';

sealed class AuthEvent {
  const AuthEvent();
}

/// App start: restore a stored session if one exists.
final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

/// A login or MFA flow produced a ready mobile session.
final class AuthSessionEstablished extends AuthEvent {
  const AuthSessionEstablished(this.session);
  final SessionContext session;
}

final class AuthMfaChallengeStarted extends AuthEvent {
  const AuthMfaChallengeStarted(this.challenge);
  final MfaChallenge challenge;
}

final class AuthMfaChallengeCancelled extends AuthEvent {
  const AuthMfaChallengeCancelled();
}

final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested({this.allDevices = false});
  final bool allDevices;
}

/// Raised by the network layer when the session can no longer be refreshed.
final class AuthSessionExpired extends AuthEvent {
  const AuthSessionExpired();
}
