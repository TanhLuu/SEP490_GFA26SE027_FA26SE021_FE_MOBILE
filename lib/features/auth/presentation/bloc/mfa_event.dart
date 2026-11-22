part of 'mfa_bloc.dart';

sealed class MfaEvent {
  const MfaEvent();
}

final class MfaVerifyCodeRequested extends MfaEvent {
  const MfaVerifyCodeRequested(this.challenge, this.code);
  final MfaChallenge challenge;
  final String code;
}

final class MfaVerifyRecoveryCodeRequested extends MfaEvent {
  const MfaVerifyRecoveryCodeRequested(this.challenge, this.recoveryCode);
  final MfaChallenge challenge;
  final String recoveryCode;
}

/// Back to the form after a submission ended (closing a challenge, dismissing an error).
final class MfaResetRequested extends MfaEvent {
  const MfaResetRequested();
}
