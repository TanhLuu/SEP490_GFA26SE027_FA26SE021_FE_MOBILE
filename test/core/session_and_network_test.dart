import 'package:bizconnect_mobile/core/auth/session_gateway.dart';
import 'package:bizconnect_mobile/core/auth/session_token_manager.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_http_adapter.dart';
import '../helpers/fakes.dart';

void main() {
  group('SessionTokenManager', () {
    test('shares one refresh between concurrent callers and persists the rotated pair', () async {
      final storage = InMemorySessionStorage()
        ..value = testTokenPair(access: 'expired', accessLifetime: Duration.zero).toJson();
      var refreshes = 0;
      final tokens = SessionTokenManager(
        storage: storage,
        refresher: (_) async {
          refreshes++;
          await Future<void>.delayed(const Duration(milliseconds: 5));
          return testTokenPair(access: 'rotated', refresh: 'rotated-refresh');
        },
      );

      final results = await Future.wait([tokens.validAccessToken(), tokens.validAccessToken()]);

      expect(results, ['rotated', 'rotated']);
      // IAM revokes the session on refresh-token reuse, so rotation must be single-flight.
      expect(refreshes, 1);
      expect(storage.value?['refreshToken'], 'rotated-refresh');
    });

    test('clears secure storage when IAM rejects the refresh token', () async {
      final storage = InMemorySessionStorage()
        ..value = testTokenPair(accessLifetime: Duration.zero).toJson();
      final tokens = SessionTokenManager(
        storage: storage,
        refresher: (_) async => throw const AppFailure(
          FailureCategory.unauthorized,
          code: 'INVALID_REFRESH_TOKEN',
          statusCode: 401,
        ),
      );

      expect(await tokens.validAccessToken(), isNull);
      expect(storage.value, isNull);
    });
  });

  test('ApiClient retries a 401 once with a refreshed token and maps IAM error codes', () async {
    final adapter = FakeHttpAdapter({
      'POST /iam/api/auth/refresh': (_) => (200, testTokenPair(access: 'fresh').toJson()),
      'GET /iam/api/accounts/me': (request) => request.authorization == 'Bearer fresh'
          ? (200, {'ok': true})
          : (401, {'code': 'UNAUTHORIZED'}),
      'POST /iam/api/auth/login': (_) => (401, {'code': 'INVALID_CREDENTIALS', 'status': 401}),
    });
    final api = ApiClient(baseUrl: 'http://gateway.test', dio: Dio()..httpClientAdapter = adapter);
    final storage = InMemorySessionStorage()..value = testTokenPair(access: 'stale').toJson();
    api.tokens = SessionTokenManager(
      storage: storage,
      refresher: (refresh) => IamSessionGateway.refresh(api, refresh),
    );

    expect(await api.get('/iam/api/accounts/me', authenticated: true), {'ok': true});
    expect(adapter.callsTo('GET /iam/api/accounts/me').map((r) => r.authorization), [
      'Bearer stale',
      'Bearer fresh',
    ]);

    await expectLater(
      api.post('/iam/api/auth/login', body: {'email': 'a@b.c', 'password': 'x'}),
      throwsA(
        isA<AppFailure>()
            .having((f) => f.category, 'category', FailureCategory.unauthorized)
            .having((f) => f.code, 'code', 'INVALID_CREDENTIALS'),
      ),
    );
  });
}
