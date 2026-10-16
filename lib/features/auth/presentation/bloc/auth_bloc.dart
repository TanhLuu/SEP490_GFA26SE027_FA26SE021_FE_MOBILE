import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/auth/access_context.dart';
import '../../../../core/auth/auth_models.dart';
import '../../../../core/auth/session_gateway.dart';

part 'auth_event.dart';
part 'auth_state.dart';

/// App-wide session state (unknown → unauthenticated / MFA challenge / authenticated). Provided at
/// the app root because routing depends on it; token custody stays in core/auth.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required this._session, this.beforeSignOut}) : super(const AuthState.unknown()) {
    on<AuthStarted>(_onStarted);
    on<AuthSessionEstablished>((event, emit) => emit(AuthState.authenticated(event.session)));
    on<AuthMfaChallengeStarted>((event, emit) => emit(AuthState.mfaChallenge(event.challenge)));
    on<AuthMfaChallengeCancelled>((_, emit) => emit(const AuthState.unauthenticated()));
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthSessionExpired>(_onSessionExpired);
    on<AuthAccountUpdated>((event, emit) {
      if (state.status == AuthStatus.authenticated) emit(state.withAccount(event.account));
    });
    on<AuthSecurityChangeSignedOut>(_onSecurityChangeSignedOut);
    _lostSubscription = _session.authenticationLost.listen((_) => add(const AuthSessionExpired()));
  }

  final SessionGateway _session;
  final Future<void> Function({required bool allDevices})? beforeSignOut;
  late final StreamSubscription<void> _lostSubscription;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    try {
      final restored = await _session.restore();
      emit(
        restored == null ? const AuthState.unauthenticated() : AuthState.authenticated(restored),
      );
    } catch (_) {
      // Offline or server failure: keep stored tokens (a later start can retry) but do not
      // present a half-restored session.
      emit(const AuthState.unauthenticated());
    }
  }

  Future<void> _onLogoutRequested(AuthLogoutRequested event, Emitter<AuthState> emit) async {
    try {
      await beforeSignOut?.call(allDevices: event.allDevices);
    } catch (_) {
      /* Push cleanup cannot block sign-out. */
    }
    await _session.logout(allDevices: event.allDevices);
    emit(const AuthState.unauthenticated(SignedOutNotice.signedOut));
  }

  Future<void> _onSecurityChangeSignedOut(
    AuthSecurityChangeSignedOut event,
    Emitter<AuthState> emit,
  ) async {
    try {
      await beforeSignOut?.call(allDevices: false);
    } catch (_) {
      /* The session may already be revoked. */
    }
    await _session.discardLocalSession();
    emit(const AuthState.unauthenticated(SignedOutNotice.securityChanged));
  }

  void _onSessionExpired(AuthSessionExpired event, Emitter<AuthState> emit) {
    if (state.status == AuthStatus.authenticated) {
      emit(const AuthState.unauthenticated(SignedOutNotice.sessionExpired));
    }
  }

  @override
  Future<void> close() async {
    await _lostSubscription.cancel();
    return super.close();
  }
}
