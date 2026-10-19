import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/features/community/data/community_repository.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'dart:async';

import 'package:bizconnect_mobile/core/auth/access_context.dart';
import 'package:bizconnect_mobile/core/auth/auth_models.dart';
import 'package:bizconnect_mobile/core/auth/session_gateway.dart';
import 'package:bizconnect_mobile/core/storage/session_storage.dart';
import 'package:bizconnect_mobile/features/account/domain/account_models.dart';
import 'package:bizconnect_mobile/features/account/domain/account_repository.dart';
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

  int discardCalls = 0;

  @override
  Future<void> logout({bool allDevices = false}) async => logoutCalls++;

  @override
  Future<void> discardLocalSession() async => discardCalls++;
}

class FakeAuthRepository implements AuthRepository {
  Future<LoginResult> Function(String email, String password)? onLogin;
  Future<TokenPair> Function(String code)? onVerifyMfaCode;
  final loginCalls = <String>[];
  Future<void> Function(String token, String password)? onResetPassword;
  Future<void> Function(String token, String password)? onInitialPassword;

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
  Future<void> completeInitialPassword({
    required String challengeToken,
    required String newPassword,
  }) => onInitialPassword!(challengeToken, newPassword);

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
      onResetPassword!(token, newPassword);
}

/// Records self-service calls; behaviour per test via the `on*` hooks.
class FakeAccountRepository implements AccountRepository {
  final calls = <String>[];
  Future<AuthAccount> Function(String displayName, String? phone)? onUpdateProfile;
  Future<void> Function(String current, String next)? onChangePassword;
  List<AccountSession> sessionList = [];
  MfaStatus status = const MfaStatus(
    enabled: false,
    factorType: null,
    verifiedAt: null,
    recoveryCodesRemaining: 0,
    requiredByPolicy: false,
  );
  Future<void> Function(String password)? onDisable;
  Future<void> Function(String code)? onReverify;
  Future<RecoveryCodes> Function(String factorId, String code)? onConfirmReset;

  @override
  Future<AuthAccount> updateProfile({required String displayName, String? phone}) {
    calls.add('updateProfile');
    return onUpdateProfile!(displayName, phone);
  }

  @override
  Future<void> changePassword({required String currentPassword, required String newPassword}) {
    calls.add('changePassword');
    return onChangePassword!(currentPassword, newPassword);
  }

  @override
  Future<List<AccountSession>> sessions() async {
    calls.add('sessions');
    return sessionList;
  }

  @override
  Future<void> revokeSession(String sessionId) async {
    calls.add('revokeSession:$sessionId');
    sessionList = sessionList.where((s) => s.id != sessionId).toList();
  }

  @override
  Future<List<AccountDevice>> devices() async => const [];

  @override
  Future<void> revokeDevice(String deviceId) async => calls.add('revokeDevice:$deviceId');

  @override
  Future<MfaStatus> mfaStatus() async {
    calls.add('mfaStatus');
    return status;
  }

  @override
  Future<TotpSetup> setupTotp({required String currentPassword}) async {
    calls.add('setupTotp');
    return const TotpSetup(
      factorId: 'factor-1',
      manualKey: 'JBSWY3DPEHPK3PXP',
      accountName: 'owner@example.com',
      issuer: 'BizConnect',
      digits: 6,
      period: 30,
    );
  }

  @override
  Future<RecoveryCodes> confirmTotp({required String factorId, required String code}) async {
    calls.add('confirmTotp:$factorId:$code');
    return const RecoveryCodes(
      codes: ['AAAA-BBBB-CCCC-DDDD', 'EEEE-FFFF-0000-1111'],
      requiresReauthentication: true,
    );
  }

  @override
  Future<TotpSetup> resetTotp({required String currentPassword}) async {
    calls.add('resetTotp');
    return const TotpSetup(
      factorId: 'replacement-1',
      manualKey: 'JBSWY3DPEHPK3PXP',
      accountName: 'owner@example.com',
      issuer: 'BizConnect',
      digits: 6,
      period: 30,
    );
  }

  @override
  Future<RecoveryCodes> confirmTotpReset({required String factorId, required String code}) async {
    calls.add('confirmTotpReset:$factorId:$code');
    if (onConfirmReset != null) return onConfirmReset!(factorId, code);
    return const RecoveryCodes(codes: ['AAAA-BBBB-CCCC-DDDD'], requiresReauthentication: true);
  }

  @override
  Future<void> disableTotp({required String currentPassword}) {
    calls.add('disableTotp');
    return onDisable!(currentPassword);
  }

  @override
  Future<RecoveryCodes> regenerateRecoveryCodes({required String currentPassword}) async {
    calls.add('regenerate');
    return const RecoveryCodes(codes: ['1111-2222-3333-4444'], requiresReauthentication: false);
  }

  @override
  Future<void> reverifyMfa({required String code}) {
    calls.add('reverify:$code');
    return onReverify!(code);
  }
}

AccountSession testSession({required String id, bool current = false, String? deviceName}) {
  final now = DateTime.now();
  return AccountSession(
    id: id,
    deviceName: deviceName,
    platform: null,
    browser: null,
    ipAddress: '203.0.113.7',
    createdAt: now.subtract(const Duration(hours: 1)),
    lastSeenAt: now,
    idleExpiresAt: now.add(const Duration(hours: 1)),
    absoluteExpiresAt: now.add(const Duration(days: 1)),
    mfaVerified: false,
    revokedAt: null,
    isCurrent: current,
  );
}

class FakeCommunityRepository extends CommunityRepository {
  FakeCommunityRepository({this.values = const []})
    : super(ApiClient(baseUrl: 'https://gateway.invalid'));
  List<CommunityAssociation> values;
  @override
  Future<List<CommunityAssociation>> associations(String companyId) async => values;
}
