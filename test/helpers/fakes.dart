import 'dart:async';

import 'package:bizconnect_mobile/core/auth/access_context.dart';
import 'package:bizconnect_mobile/core/auth/auth_models.dart';
import 'package:bizconnect_mobile/core/auth/session_gateway.dart';
import 'package:bizconnect_mobile/core/storage/session_storage.dart';
import 'package:bizconnect_mobile/features/auth/domain/auth_repository.dart';

// Synthetic test data only; never real credentials or tokens.

TokenPair testTokenPair({
  String access = 'test-access',
  String refresh = 'test-refresh',
  Duration accessLifetime = const Duration(minutes: 15),
}) {
  final now = DateTime.now();
  return TokenPair(
    accessToken: access,
    refreshToken: refresh,
    accessTokenExpiresAt: now.add(accessLifetime),
    refreshTokenExpiresAt: now.add(const Duration(days: 1)),
    sessionId: '7f1c9a52-0000-4000-8000-000000000001',
  );
}

const testAccount = AuthAccount(
  id: '3d2b1c0a-0000-4000-8000-000000000002',
  email: 'owner@example.com',
  displayName: 'Nguyễn Văn An',
  phone: null,
  status: AccountStatus.active,
  emailVerifiedAt: null,
  createdAt: null,
);

/// An authoritative access context, as IAM would report it for [role].
ResolvedAccess resolvedAccess(SystemRole role) => ResolvedAccess(
  role: role,
  scopeType: role.scopeType,
  scopeId: role == SystemRole.superAdmin ? null : '9a8b7c6d-0000-4000-8000-000000000003',
);

MfaChallenge testChallenge() => MfaChallenge(
  challengeToken: 'test-challenge',
  expiresAt: DateTime.now().add(const Duration(minutes: 5)),
  availableMethods: const ['TOTP', 'RECOVERY_CODE'],
);

class InMemorySessionStorage implements SessionStorage {
  Map<String, String>? value;

  @override
  Future<void> clear() async => value = null;

  @override
  Future<Map<String, String>?> read() async => value;

  @override
  Future<void> write(Map<String, String> session) async => value = Map.of(session);
}

class FakeSessionGateway implements SessionGateway {
  final _lost = StreamController<void>.broadcast();
  SessionContext? restored;

  /// Access context reported for established sessions; injected per test (never from production).
  AccessContext access = const UnresolvedAccess();
  final established = <TokenPair>[];
  int logoutCalls = 0;

  void loseAuthentication() => _lost.add(null);

  @override
  Stream<void> get authenticationLost => _lost.stream;

  @override
  Future<SessionContext?> restore() async => restored;

  @override
  Future<SessionContext> establish(TokenPair pair) async {
    established.add(pair);
    return SessionContext(account: testAccount, access: access);
  }

  @override
  Future<void> logout({bool allDevices = false}) async => logoutCalls++;
}

class FakeAuthRepository implements AuthRepository {
  Future<LoginResult> Function(String email, String password)? onLogin;
  Future<TokenPair> Function(String code)? onVerifyMfaCode;
  final loginCalls = <String>[];

  @override
  Future<LoginResult> login({required String email, required String password}) {
    loginCalls.add(email);
    return onLogin!(email, password);
  }

  @override
  Future<TokenPair> verifyMfaCode({required String challengeToken, required String code}) =>
      onVerifyMfaCode!(code);

  @override
  Future<TokenPair> verifyRecoveryCode({
    required String challengeToken,
    required String recoveryCode,
  }) => throw UnimplementedError();

  @override
  Future<void> register(RegistrationRequest request) => throw UnimplementedError();

  @override
  Future<void> verifyEmail(String token) => throw UnimplementedError();

  @override
  Future<void> resendVerification(String email) => throw UnimplementedError();

  @override
  Future<void> forgotPassword(String email) => throw UnimplementedError();

  @override
  Future<void> resetPassword({required String token, required String newPassword}) =>
      throw UnimplementedError();
}
