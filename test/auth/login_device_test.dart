import 'package:bizconnect_mobile/core/auth/login_device.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/core/network/iam_paths.dart';
import 'package:bizconnect_mobile/core/storage/session_storage.dart';
import 'package:bizconnect_mobile/features/account/data/iam_account_repository.dart';
import 'package:bizconnect_mobile/features/auth/data/iam_auth_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _Tokens implements AccessTokenSource {
  @override
  Future<String?> validAccessToken() async => 'test-token';
  @override
  Future<String?> refreshAccessToken() async => null;
  @override
  Future<void> onAuthenticationLost() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('vn.bizconnect/login-device');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => {'name': 'Samsung SM-A715F', 'platform': 'Android 13'},
    );
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('installation identity survives sign out and new store instances', () async {
    final first = await LoginDeviceStore().load();
    expect(first['identifier'], isNotEmpty);
    await SecureSessionStorage().write({'accessToken': 'test'});
    await SecureSessionStorage().clear();
    expect(await LoginDeviceStore().load(), first);
    final other = await Future.wait([LoginDeviceStore().load()]);
    expect(other.single['identifier'], first['identifier']);
  });

  test('missing native metadata retains identity and omits invented names', () async {
    messenger.setMockMethodCallHandler(channel, null);
    final device = await LoginDeviceStore().load();
    expect(device.keys, ['identifier']);
    expect(device['identifier'], isNotEmpty);
  });

  test('metadata fits the IAM name and platform limits', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => {'name': 'n' * 200, 'platform': 'p' * 100},
    );
    final device = await LoginDeviceStore().load();
    expect(device['name']!.length, 150);
    expect(device['platform']!.length, 50);
  });

  test('login sends installation identity with the credentials through Gateway', () async {
    final dio = Dio();
    RequestOptions? request;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          request = options;
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {
                'accessToken': 'test-access',
                'refreshToken': 'test-refresh',
                'sessionId': 'session',
                'accessTokenExpiresAt': '2030-01-01T00:00:00Z',
                'refreshTokenExpiresAt': '2030-02-01T00:00:00Z',
              },
            ),
          );
        },
      ),
    );
    final api = ApiClient(baseUrl: 'https://gateway.test', dio: dio);
    await IamAuthRepository(api).login(email: 'owner@example.test', password: 'test-password');
    expect(request!.path, IamPaths.login);
    expect(request!.data, {
      'email': 'owner@example.test',
      'password': 'test-password',
      'device': await LoginDeviceStore().load(),
      'channel': 'BUSINESS_MOBILE',
    });
  });

  for (final currentDevice in <String?>['phone', null]) {
    test('current device follows the current session, including legacy $currentDevice', () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            final date = '2026-11-13T00:00:00Z';
            final sessions = [
              {
                'sessionId': 'other-session',
                'deviceId': 'desktop',
                'isCurrent': false,
                'createdAt': date,
                'lastSeenAt': date,
                'idleExpiresAt': date,
                'absoluteExpiresAt': date,
              },
              {
                'sessionId': 'current-session',
                'deviceId': currentDevice,
                'isCurrent': true,
                'createdAt': date,
                'lastSeenAt': date,
                'idleExpiresAt': date,
                'absoluteExpiresAt': date,
              },
            ];
            final devices = [
              for (final id in ['desktop', 'phone'])
                {'deviceId': id, 'firstSeenAt': date, 'lastSeenAt': date},
            ];
            expect(options.headers['Authorization'], 'Bearer test-token');
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: options.path == IamPaths.mySessions ? sessions : devices,
              ),
            );
          },
        ),
      );
      final api = ApiClient(baseUrl: 'https://gateway.test', dio: dio)..tokens = _Tokens();
      final devices = await IamAccountRepository(api).devices();
      expect(devices.first.isCurrent, isFalse);
      expect(devices.last.isCurrent, currentDevice != null);
    });
  }
}
