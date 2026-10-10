import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/auth/auth_models.dart';
import '../../../../core/error/app_failure.dart';
import '../../../auth/presentation/bloc/submission_cubit.dart';
import '../../domain/account_models.dart';
import '../../domain/account_repository.dart';

AppFailure _asFailure(Object error) =>
    error is AppFailure ? error : const AppFailure(FailureCategory.unexpected);

class ProfileCubit extends SubmissionCubit<AuthAccount> {
  ProfileCubit(this._repository);
  final AccountRepository _repository;

  Future<void> save({required String displayName, required String phone}) {
    final trimmedPhone = phone.trim();
    return run(
      () => _repository.updateProfile(
        displayName: displayName.trim(),
        phone: trimmedPhone.isEmpty ? null : trimmedPhone,
      ),
    );
  }
}

class ChangePasswordCubit extends SubmissionCubit<void> {
  ChangePasswordCubit(this._repository);
  final AccountRepository _repository;

  Future<void> submit({required String currentPassword, required String newPassword}) => run(
    () => _repository.changePassword(currentPassword: currentPassword, newPassword: newPassword),
  );
}

/// List with a per-item revoke action (sessions, devices).
final class RevocableListState<T> {
  const RevocableListState({
    this.loading = true,
    this.items = const [],
    this.loadFailure,
    this.revokingId,
    this.actionFailure,
  });

  final bool loading;
  final List<T> items;
  final AppFailure? loadFailure;
  final String? revokingId;
  final AppFailure? actionFailure;
}

class RevocableListCubit<T> extends Cubit<RevocableListState<T>> {
  RevocableListCubit({required this._load, required this._revoke}) : super(RevocableListState<T>());

  final Future<List<T>> Function() _load;
  final Future<void> Function(String id) _revoke;

  Future<void> load() async {
    emit(RevocableListState<T>(items: state.items));
    try {
      final items = await _load();
      if (!isClosed) emit(RevocableListState<T>(loading: false, items: items));
    } catch (error) {
      if (!isClosed) {
        emit(
          RevocableListState<T>(loading: false, items: state.items, loadFailure: _asFailure(error)),
        );
      }
    }
  }

  Future<void> revoke(String id) async {
    if (state.revokingId != null) return;
    emit(RevocableListState<T>(loading: false, items: state.items, revokingId: id));
    try {
      await _revoke(id);
      if (!isClosed) await load();
    } catch (error) {
      if (!isClosed) {
        emit(
          RevocableListState<T>(
            loading: false,
            items: state.items,
            actionFailure: _asFailure(error),
          ),
        );
      }
    }
  }
}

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

class TwoFactorCubit extends Cubit<TwoFactorState> {
  TwoFactorCubit(this._repository) : super(const TwoFactorState());

  final AccountRepository _repository;

  /// One status request per screen visit: IAM rate-limits all MFA endpoints together.
  Future<void> load() async {
    emit(state.copyWith(loading: true));
    try {
      final status = await _repository.mfaStatus();
      if (!isClosed) emit(state.copyWith(status: status, loading: false));
    } catch (error) {
      if (!isClosed) emit(state.copyWith(loading: false, loadFailure: _asFailure(error)));
    }
  }

  Future<void> _act(Future<TwoFactorState> Function() action) async {
    if (state.busy) return;
    emit(state.copyWith(busy: true, clearFailure: true));
    try {
      final next = await action();
      if (!isClosed) emit(next.copyWith(busy: false, clearFailure: true));
    } catch (error) {
      final failure = _asFailure(error);
      if (!isClosed) {
        emit(
          state.copyWith(
            busy: false,
            failure: failure,
            needsReverify: failure.code == 'MFA_REAUTHENTICATION_REQUIRED',
          ),
        );
      }
    }
  }

  Future<void> startSetup(String currentPassword) => _act(() async {
    final setup = await _repository.setupTotp(currentPassword: currentPassword);
    return state.copyWith(setup: setup, replacingAuthenticator: false);
  });

  Future<void> startReset(String currentPassword) => _act(() async {
    final setup = await _repository.resetTotp(currentPassword: currentPassword);
    return state.copyWith(setup: setup, replacingAuthenticator: true, needsReverify: false);
  });

  Future<void> confirm(String code) async {
    final setup = state.setup;
    if (setup == null) return;
    await _act(() async {
      final codes = state.replacingAuthenticator
          ? await _repository.confirmTotpReset(factorId: setup.factorId, code: code)
          : await _repository.confirmTotp(factorId: setup.factorId, code: code);
      return state.copyWith(clearSetup: true, codes: codes, needsReverify: false);
    });
  }

  void cancelSetup() => emit(state.copyWith(clearSetup: true, clearFailure: true));

  Future<void> regenerate(String currentPassword) => _act(() async {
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

  Future<void> disable(String currentPassword) => _act(() async {
    await _repository.disableTotp(currentPassword: currentPassword);
    return state.copyWith(needsReverify: false, signedOutRequired: true);
  });

  /// Satisfies `MFA_REAUTHENTICATION_REQUIRED`; the user then repeats the action.
  Future<void> reverify(String code) => _act(() async {
    await _repository.reverifyMfa(code: code);
    return state.copyWith(needsReverify: false);
  });

  void dismissCodes() => emit(state.copyWith(clearCodes: true));
}
