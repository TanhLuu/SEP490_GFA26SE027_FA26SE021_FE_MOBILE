import 'package:bizconnect_mobile/core/auth/access_context.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/features/auth/data/iam_auth_repository.dart';
import 'package:bizconnect_mobile/features/auth/domain/auth_repository.dart';
import 'package:bizconnect_mobile/features/auth/domain/auth_validators.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_http_adapter.dart';

void main() {
  test('validators mirror the IAM password policy, email normalization and token format', () {
    expect(AuthValidators.normalizeEmail('  Owner@Example.COM '), 'owner@example.com');
    expect(AuthValidators.email('not-an-email'), isNotNull);
    expect(AuthValidators.newPassword('Sample#Pass2026'), isNull);
    for (final weak in [
      'Short#1a',
      'nouppercase#2026',
      'NOLOWERCASE#2026',
      'NoDigits#Pass',
      'NoSymbol2026Ab',
    ]) {
      expect(AuthValidators.newPassword(weak), isNotNull, reason: weak);
    }
    expect(AuthValidators.actionToken('A' * 43), isNull);
    expect(AuthValidators.actionToken('A' * 42), isNotNull);
    expect(AuthValidators.totpCode('12345a'), isNotNull);
  });

  test('access context is resolved only for a SYSTEM role at its own IAM scope type', () {
    Map<String, Object?> answer(String scopeType, String code) => {
      'scopeType': scopeType,
      'scopeId': null,
      'roles': [
        {'code': code, 'type': 'SYSTEM'},
      ],
    };

    final platform = accessContextFromEffectivePermissions(answer('PLATFORM', 'SUPER_ADMIN'));
    expect((platform as ResolvedAccess).role, SystemRole.superAdmin);
    expect(platform.scopeId, isNull);
    // A role reported at an incompatible scope, a custom role or no role is never promoted.
    expect(
      accessContextFromEffectivePermissions(answer('PLATFORM', 'BUSINESS_OWNER')),
      isA<UnresolvedAccess>(),
    );
    expect(
      accessContextFromEffectivePermissions({
        'scopeType': 'TENANT',
        'roles': [
          {'code': 'BAN_SU_KIEN', 'type': 'CUSTOM'},
        ],
      }),
      isA<UnresolvedAccess>(),
    );
  });

  test('IAM repository sends exact DTOs and maps login challenges', () async {
    var loginReply = (
      200,
      <String, Object?>{
        'authenticationStatus': 'MFA_REQUIRED',
        'mfaChallengeToken': 'challenge',
        'challengeExpiresAt': '2030-01-01T00:00:00Z',
        'availableMethods': ['TOTP', 'RECOVERY_CODE'],
      },
    );
    final adapter = FakeHttpAdapter({
      'POST /iam/api/auth/register': (_) =>
          (201, {'accountId': 'a1', 'status': 'PENDING_VERIFICATION'}),
      'POST /iam/api/auth/login': (_) => loginReply,
    });
    final repository = IamAuthRepository(
      ApiClient(baseUrl: 'http://gateway.test', dio: Dio()..httpClientAdapter = adapter),
    );

    await repository.register(
      const RegistrationRequest(
        email: 'owner@example.com',
        password: 'Sample#Pass2026',
        displayName: 'Nguyễn Văn An',
      ),
    );
    // IAM rejects unknown JSON members, so no confirmPassword is ever sent.
    expect(adapter.callsTo('POST /iam/api/auth/register').single.body, {
      'email': 'owner@example.com',
      'password': 'Sample#Pass2026',
      'displayName': 'Nguyễn Văn An',
      'phone': null,
    });

    final challenged = await repository.login(email: 'owner@example.com', password: 'x');
    expect(challenged, isA<LoginNeedsMfa>());
    expect((challenged as LoginNeedsMfa).challenge.allowsRecoveryCode, isTrue);

    loginReply = (
      200,
      {
        'authenticationStatus': 'MFA_ENROLLMENT_REQUIRED',
        'mfaChallengeToken': 'challenge',
        'challengeExpiresAt': '2030-01-01T00:00:00Z',
        'availableMethods': ['TOTP_ENROLLMENT'],
      },
    );
    expect(
      await repository.login(email: 'admin@example.com', password: 'x'),
      isA<LoginNeedsMfaEnrollment>(),
    );
  });
  test('initial password challenge is not a token pair and uses the exact anonymous DTO', () async {
    final adapter = FakeHttpAdapter({
      'POST /iam/api/auth/login': (_) => (
        200,
        {
          'authenticationStatus': 'PASSWORD_CHANGE_REQUIRED',
          'mfaChallengeToken': 'purpose-bound-challenge',
          'challengeExpiresAt': '2030-01-01T00:00:00Z',
          'availableMethods': ['PASSWORD_CHANGE'],
        },
      ),
      'POST /iam/api/auth/initial-password': (_) => (204, null),
    });
    final repository = IamAuthRepository(
      ApiClient(baseUrl: 'http://gateway.test', dio: Dio()..httpClientAdapter = adapter),
    );
    final result = await repository.login(email: 'owner@example.test', password: 'temporary');
    expect(result, isA<LoginNeedsInitialPassword>());
    await repository.completeInitialPassword(
      challengeToken: (result as LoginNeedsInitialPassword).challengeToken,
      newPassword: 'New#Pass2026',
    );
    expect(adapter.callsTo('POST /iam/api/auth/initial-password').single.body, {
      'challengeToken': 'purpose-bound-challenge',
      'newPassword': 'New#Pass2026',
    });
    expect(adapter.callsTo('POST /iam/api/auth/initial-password').single.authorization, isNull);
  });
}
