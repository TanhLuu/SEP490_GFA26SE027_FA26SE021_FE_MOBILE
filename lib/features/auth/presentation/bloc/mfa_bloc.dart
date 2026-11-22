import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/auth/auth_models.dart';
import '../../../../core/auth/session_gateway.dart';
import '../../domain/auth_repository.dart';
import 'sign_in_outcome.dart';
import '../../../../core/bloc/submission_bloc.dart';

part 'mfa_event.dart';

class MfaBloc extends SubmissionBloc<MfaEvent, SignInOutcome> {
  MfaBloc({required this._repository, required this._session}) {
    on<MfaVerifyCodeRequested>(_onVerifyCode);
    on<MfaResetRequested>((event, emit) {
      if (!state.isSubmitting) emit(const SubmissionState.idle());
    });
    on<MfaVerifyRecoveryCodeRequested>(_onVerifyRecoveryCode);
  }

  final AuthRepository _repository;
  final SessionGateway _session;

  Future<void> _onVerifyCode(
    MfaVerifyCodeRequested event,
    Emitter<SubmissionState<SignInOutcome>> emit,
  ) {
    final MfaVerifyCodeRequested(:challenge, :code) = event;
    return run(
      emit,
      () async => SignedIn(
        await _session.establish(
          await _repository.verifyMfaCode(challengeToken: challenge.challengeToken, code: code),
        ),
      ),
    );
  }

  Future<void> _onVerifyRecoveryCode(
    MfaVerifyRecoveryCodeRequested event,
    Emitter<SubmissionState<SignInOutcome>> emit,
  ) {
    final MfaVerifyRecoveryCodeRequested(:challenge, :recoveryCode) = event;
    return run(
      emit,
      () async => SignedIn(
        await _session.establish(
          await _repository.verifyRecoveryCode(
            challengeToken: challenge.challengeToken,
            recoveryCode: recoveryCode,
          ),
        ),
      ),
    );
  }
}
