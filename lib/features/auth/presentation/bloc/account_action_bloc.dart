import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/auth_repository.dart';
import '../../domain/auth_validators.dart';
import '../../../../core/bloc/submission_bloc.dart';

part 'account_action_event.dart';

/// Runs one anonymous IAM action (verify email, resend, forgot or reset password).
class AccountActionBloc extends SubmissionBloc<AccountActionEvent, void> {
  AccountActionBloc(this._repository) {
    on<AccountActionCompleteInitialPasswordRequested>(_onCompleteInitialPassword);
    on<AccountActionVerifyEmailRequested>(_onVerifyEmail);
    on<AccountActionResendVerificationRequested>(_onResendVerification);
    on<AccountActionForgotPasswordRequested>(_onForgotPassword);
    on<AccountActionResetPasswordRequested>(_onResetPassword);
  }
  final AuthRepository _repository;

  Future<void> _onCompleteInitialPassword(
    AccountActionCompleteInitialPasswordRequested event,
    Emitter<SubmissionState<void>> emit,
  ) {
    final AccountActionCompleteInitialPasswordRequested(:challengeToken, :newPassword) = event;
    return run(
      emit,
      () => _repository.completeInitialPassword(
        challengeToken: challengeToken,
        newPassword: newPassword,
      ),
    );
  }

  Future<void> _onVerifyEmail(
    AccountActionVerifyEmailRequested event,
    Emitter<SubmissionState<void>> emit,
  ) {
    final AccountActionVerifyEmailRequested(:email, :code) = event;
    return run(
      emit,
      () => _repository.verifyEmail(AuthValidators.normalizeEmail(email), code.trim()),
    );
  }

  Future<void> _onResendVerification(
    AccountActionResendVerificationRequested event,
    Emitter<SubmissionState<void>> emit,
  ) {
    final AccountActionResendVerificationRequested(:email) = event;
    return run(emit, () => _repository.resendVerification(AuthValidators.normalizeEmail(email)));
  }

  Future<void> _onForgotPassword(
    AccountActionForgotPasswordRequested event,
    Emitter<SubmissionState<void>> emit,
  ) {
    final AccountActionForgotPasswordRequested(:email) = event;
    return run(emit, () => _repository.forgotPassword(AuthValidators.normalizeEmail(email)));
  }

  Future<void> _onResetPassword(
    AccountActionResetPasswordRequested event,
    Emitter<SubmissionState<void>> emit,
  ) {
    final AccountActionResetPasswordRequested(:email, :code, :newPassword) = event;
    return run(
      emit,
      () => _repository.resetPassword(
        email: AuthValidators.normalizeEmail(email),
        code: code.trim(),
        newPassword: newPassword,
      ),
    );
  }
}
