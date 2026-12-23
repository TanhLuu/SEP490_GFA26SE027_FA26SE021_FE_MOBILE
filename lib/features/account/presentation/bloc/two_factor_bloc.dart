import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';

import '../../domain/account_models.dart';
import '../../domain/account_repository.dart';
import '../../../../core/error/as_failure.dart';

part 'two_factor_event.dart';

/// Two-factor (TOTP) self-service state. The TOTP seed and recovery codes live only here, in memory.
final class TwoFactorState {
  const TwoFactorState({
    this.status,
    this.loading = true,
    this.loadFailure,
    this.setup,
    this.replacingAuthenticator = false,
    this.codes,
    this.busy = false,
    this.failure,
    this.needsReverify = false,
    this.signedOutRequired = false,
  });

  final MfaStatus? status;
  final bool loading;
  final AppFailure? loadFailure;

  /// Pending enrollment (between setup and confirm).
  final TotpSetup? setup;
  final bool replacingAuthenticator;

  /// Recovery codes just returned by IAM; shown once.
  final RecoveryCodes? codes;
  final bool busy;
  final AppFailure? failure;

  /// IAM asked for a recent MFA verification before the last action.
  final bool needsReverify;

  /// IAM revoked every session; the screen must end the local session.
  final bool signedOutRequired;

  TwoFactorState copyWith({
    MfaStatus? status,
    bool? loading,
    AppFailure? loadFailure,
    TotpSetup? setup,
    bool clearSetup = false,
    bool? replacingAuthenticator,
    RecoveryCodes? codes,
    bool clearCodes = false,
    bool? busy,
    AppFailure? failure,
    bool clearFailure = false,
    bool? needsReverify,
    bool? signedOutRequired,
  }) => TwoFactorState(
    status: status ?? this.status,
    loading: loading ?? this.loading,
    loadFailure: loadFailure,
    setup: clearSetup ? null : setup ?? this.setup,
    replacingAuthenticator: clearSetup
        ? false
        : replacingAuthenticator ?? this.replacingAuthenticator,
    codes: clearCodes ? null : codes ?? this.codes,
    busy: busy ?? this.busy,
    failure: clearFailure ? null : failure ?? this.failure,
    needsReverify: needsReverify ?? this.needsReverify,
    signedOutRequired: signedOutRequired ?? this.signedOutRequired,
  );
}

class TwoFactorBloc extends Bloc<TwoFactorEvent, TwoFactorState> {
  TwoFactorBloc(this._repository) : super(const TwoFactorState()) {
    on<TwoFactorLoadRequested>(_onLoad);
    on<TwoFactorStartSetupRequested>(_onStartSetup);
    on<TwoFactorStartResetRequested>(_onStartReset);
    on<TwoFactorConfirmRequested>(_onConfirm);
    on<TwoFactorCancelSetupRequested>(_onCancelSetup);
    on<TwoFactorRegenerateRequested>(_onRegenerate);
    on<TwoFactorDisableRequested>(_onDisable);
    on<TwoFactorReverifyRequested>(_onReverify);
    on<TwoFactorDismissCodesRequested>(_onDismissCodes);
  }

  final AccountRepository _repository;

  Future<void> _onLoad(TwoFactorLoadRequested event, Emitter<TwoFactorState> emit) async {
    emit(state.copyWith(loading: true));
    try {
      final status = await _repository.mfaStatus();
      if (!isClosed) emit(state.copyWith(status: status, loading: false));
    } catch (error) {
      if (!isClosed) emit(state.copyWith(loading: false, loadFailure: asFailure(error)));
    }
  }

  /// [verifying]: the action is the verification itself, so a wrong code keeps asking for one.
  Future<void> _act(
    Emitter<TwoFactorState> emit,
    Future<TwoFactorState> Function() action, {
    bool verifying = false,
  }) async {
    if (state.busy) return;
    emit(state.copyWith(busy: true, clearFailure: true));
    try {
      final next = await action();
      if (!isClosed) emit(next.copyWith(busy: false, clearFailure: true));
    } catch (error) {
      final failure = asFailure(error);
      if (!isClosed) {
        emit(
          state.copyWith(
            busy: false,
            failure: failure,
            needsReverify: verifying || failure.code == 'MFA_REAUTHENTICATION_REQUIRED',
          ),
        );
      }
    }
  }

  Future<void> _onStartSetup(TwoFactorStartSetupRequested event, Emitter<TwoFactorState> emit) {
    final TwoFactorStartSetupRequested(:currentPassword) = event;
    return _act(emit, () async {
      final setup = await _repository.setupTotp(currentPassword: currentPassword);
      return state.copyWith(setup: setup, replacingAuthenticator: false);
    });
  }

  Future<void> _onStartReset(TwoFactorStartResetRequested event, Emitter<TwoFactorState> emit) {
    final TwoFactorStartResetRequested(:currentPassword) = event;
    return _act(emit, () async {
      final setup = await _repository.resetTotp(currentPassword: currentPassword);
      return state.copyWith(setup: setup, replacingAuthenticator: true, needsReverify: false);
    });
  }

  Future<void> _onConfirm(TwoFactorConfirmRequested event, Emitter<TwoFactorState> emit) async {
    final TwoFactorConfirmRequested(:code) = event;
    final setup = state.setup;
    if (setup == null) return;
    await _act(emit, () async {
      final codes = state.replacingAuthenticator
          ? await _repository.confirmTotpReset(factorId: setup.factorId, code: code)
          : await _repository.confirmTotp(factorId: setup.factorId, code: code);
      return state.copyWith(clearSetup: true, codes: codes, needsReverify: false);
    });
  }

  void _onCancelSetup(TwoFactorCancelSetupRequested event, Emitter<TwoFactorState> emit) =>
      emit(state.copyWith(clearSetup: true, clearFailure: true));

  Future<void> _onRegenerate(TwoFactorRegenerateRequested event, Emitter<TwoFactorState> emit) {
    final TwoFactorRegenerateRequested(:currentPassword) = event;
    return _act(emit, () async {
      final codes = await _repository.regenerateRecoveryCodes(currentPassword: currentPassword);
      final status = state.status;
      return state.copyWith(
        codes: codes,
        needsReverify: false,
        status: status == null
            ? null
            : MfaStatus(
                enabled: status.enabled,
                factorType: status.factorType,
                verifiedAt: status.verifiedAt,
                recoveryCodesRemaining: codes.codes.length,
                requiredByPolicy: status.requiredByPolicy,
              ),
      );
    });
  }

  Future<void> _onDisable(TwoFactorDisableRequested event, Emitter<TwoFactorState> emit) {
    final TwoFactorDisableRequested(:currentPassword) = event;
    return _act(emit, () async {
      await _repository.disableTotp(currentPassword: currentPassword);
      return state.copyWith(needsReverify: false, signedOutRequired: true);
    });
  }

  Future<void> _onReverify(TwoFactorReverifyRequested event, Emitter<TwoFactorState> emit) {
    final TwoFactorReverifyRequested(:code) = event;
    return _act(emit, () async {
      await _repository.reverifyMfa(code: code);
      return state.copyWith(needsReverify: false);
    }, verifying: true);
  }

  void _onDismissCodes(TwoFactorDismissCodesRequested event, Emitter<TwoFactorState> emit) =>
      emit(state.copyWith(clearCodes: true));
}
