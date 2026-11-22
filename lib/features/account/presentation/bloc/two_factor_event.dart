part of 'two_factor_bloc.dart';

sealed class TwoFactorEvent {
  const TwoFactorEvent();
}

/// One status request per screen visit: IAM rate-limits all MFA endpoints together.
final class TwoFactorLoadRequested extends TwoFactorEvent {
  const TwoFactorLoadRequested();
}

final class TwoFactorStartSetupRequested extends TwoFactorEvent {
  const TwoFactorStartSetupRequested(this.currentPassword);
  final String currentPassword;
}

final class TwoFactorStartResetRequested extends TwoFactorEvent {
  const TwoFactorStartResetRequested(this.currentPassword);
  final String currentPassword;
}

final class TwoFactorConfirmRequested extends TwoFactorEvent {
  const TwoFactorConfirmRequested(this.code);
  final String code;
}

final class TwoFactorCancelSetupRequested extends TwoFactorEvent {
  const TwoFactorCancelSetupRequested();
}

final class TwoFactorRegenerateRequested extends TwoFactorEvent {
  const TwoFactorRegenerateRequested(this.currentPassword);
  final String currentPassword;
}

final class TwoFactorDisableRequested extends TwoFactorEvent {
  const TwoFactorDisableRequested(this.currentPassword);
  final String currentPassword;
}

/// Satisfies `MFA_REAUTHENTICATION_REQUIRED`; the user then repeats the action.
final class TwoFactorReverifyRequested extends TwoFactorEvent {
  const TwoFactorReverifyRequested(this.code);
  final String code;
}

final class TwoFactorDismissCodesRequested extends TwoFactorEvent {
  const TwoFactorDismissCodesRequested();
}
