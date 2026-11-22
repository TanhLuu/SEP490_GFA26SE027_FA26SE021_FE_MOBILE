part of 'account_action_bloc.dart';

sealed class AccountActionEvent {
  const AccountActionEvent();
}

final class AccountActionCompleteInitialPasswordRequested extends AccountActionEvent {
  const AccountActionCompleteInitialPasswordRequested({
    required this.challengeToken,
    required this.newPassword,
  });
  final String challengeToken;
  final String newPassword;
}

final class AccountActionVerifyEmailRequested extends AccountActionEvent {
  const AccountActionVerifyEmailRequested(this.email, this.code);
  final String email;
  final String code;
}

final class AccountActionResendVerificationRequested extends AccountActionEvent {
  const AccountActionResendVerificationRequested(this.email);
  final String email;
}

final class AccountActionForgotPasswordRequested extends AccountActionEvent {
  const AccountActionForgotPasswordRequested(this.email);
  final String email;
}

final class AccountActionResetPasswordRequested extends AccountActionEvent {
  const AccountActionResetPasswordRequested({
    required this.email,
    required this.code,
    required this.newPassword,
  });
  final String email;
  final String code;
  final String newPassword;
}
