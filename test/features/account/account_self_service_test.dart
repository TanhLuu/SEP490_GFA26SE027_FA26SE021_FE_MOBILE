import 'package:bizconnect_mobile/app/app.dart';
import 'package:bizconnect_mobile/core/auth/access_context.dart';
import 'package:bizconnect_mobile/core/auth/auth_models.dart';
import 'package:bizconnect_mobile/core/auth/session_gateway.dart';
import 'package:bizconnect_mobile/core/auth/session_token_manager.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/features/account/data/iam_account_repository.dart';
import 'package:bizconnect_mobile/features/account/domain/account_models.dart';
import 'package:dio/dio.dart';
import 'package:bizconnect_mobile/features/account/presentation/bloc/account_cubits.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_http_adapter.dart';
import '../../helpers/fakes.dart';
import '../../helpers/tap_visible.dart';
import '../../helpers/shell_navigation.dart';

const _owner = AuthAccount(
  id: '3d2b1c0a-0000-4000-8000-000000000002',
  email: 'owner@example.com',
  displayName: 'Nguyễn Văn An',
  phone: null,
  status: AccountStatus.active,
  emailVerifiedAt: null,
  createdAt: null,
);

/// Starts the app with a restored session and opens the account hub.
Future<void> _openAccount(
  WidgetTester tester,
  FakeAccountRepository account,
  FakeSessionGateway session, {
  AccessContext? access,
}) async {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  session.restored = SessionContext(
    account: _owner,
    access: access ?? resolvedAccess(SystemRole.businessOwner),
  );
  await tester.pumpWidget(
    BizConnectApp(
      authRepository: FakeAuthRepository(),
      accountRepository: account,
      session: session,
      communityRepository: FakeCommunityRepository(),
    ),
  );
  await tester.pumpAndSettle();
  if (access == null) {
    await openAccountFromMenu(tester);
  } else {
    await tester.tap(find.widgetWithText(FilledButton, 'Tài khoản của tôi'));
  }
  await tester.pumpAndSettle();
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<void> _openTile(WidgetTester tester, String title) async {
  final tile = find.text(title);
  await tester.scrollUntilVisible(tile, 120, scrollable: pageScrollable.first);
  await tester.pumpAndSettle();
  await tester.tap(tile);
  await tester.pumpAndSettle();
}

void main() {
  late FakeAccountRepository account;
  late FakeSessionGateway session;

  setUp(() {
    account = FakeAccountRepository();
    session = FakeSessionGateway();
  });

  test('IAM repository sends the exact self-service DTOs and parses sessions', () async {
    final adapter = FakeHttpAdapter({
      'PATCH /iam/api/accounts/me': (r) => (
        200,
        {
          'accountId': 'a1',
          'email': 'owner@example.com',
          'displayName': 'Tên mới',
          'phone': null,
          'status': 'ACTIVE',
        },
      ),
      'POST /iam/api/accounts/me/change-password': (_) => (204, null),
      'GET /iam/api/accounts/me/sessions': (_) => (
        200,
        [
          {
            'sessionId': 's1',
            'deviceId': null,
            'ipAddress': '203.0.113.7',
            'createdAt': '2026-10-06T08:00:00Z',
            'lastSeenAt': '2026-10-06T09:00:00Z',
            'idleExpiresAt': '2099-01-01T00:00:00Z',
            'absoluteExpiresAt': '2099-01-01T00:00:00Z',
            'mfaVerified': false,
            'revokedAt': null,
            'isCurrent': true,
          },
        ],
      ),
      'DELETE /iam/api/accounts/me/mfa/totp': (_) => (204, null),
    });
    final api = ApiClient(baseUrl: 'http://gateway.test', dio: Dio()..httpClientAdapter = adapter);
    api.tokens = SessionTokenManager(
      storage: InMemorySessionStorage()..value = testTokenPair().toJson(),
      refresher: (_) async => testTokenPair(),
    );
    final repository = IamAccountRepository(api);

    final updated = await repository.updateProfile(displayName: 'Tên mới');
    await repository.changePassword(currentPassword: 'Old#Pass2026', newPassword: 'New#Pass2026');
    final sessions = await repository.sessions();
    await repository.disableTotp(currentPassword: 'Old#Pass2026');

    expect(updated.displayName, 'Tên mới');
    expect(adapter.callsTo('PATCH /iam/api/accounts/me').single.body, {
      'displayName': 'Tên mới',
      'phone': null,
    });
    expect(adapter.callsTo('POST /iam/api/accounts/me/change-password').single.body, {
      'currentPassword': 'Old#Pass2026',
      'newPassword': 'New#Pass2026',
    });
    expect(sessions.single.isCurrent, isTrue);
    expect(sessions.single.isActiveAt(DateTime.now()), isTrue);
    expect(adapter.callsTo('DELETE /iam/api/accounts/me/mfa/totp').single.body, {
      'currentPassword': 'Old#Pass2026',
    });
  });

  test('replacement TOTP uses the exact authenticated reset contracts', () async {
    final adapter = FakeHttpAdapter({
      'POST /iam/api/accounts/me/mfa/totp/reset': (_) => (
        200,
        {
          'factorId': 'new-factor',
          'manualKey': 'JBSWY3DPEHPK3PXP',
          'accountName': 'owner@example.com',
          'issuer': 'BizConnect',
          'digits': 6,
          'period': 30,
        },
      ),
      'POST /iam/api/accounts/me/mfa/totp/reset/confirm': (_) => (
        200,
        {
          'recoveryCodes': ['AAAA-BBBB-CCCC-DDDD'],
          'requiresReauthentication': true,
        },
      ),
    });
    final api = ApiClient(baseUrl: 'http://gateway.test', dio: Dio()..httpClientAdapter = adapter);
    api.tokens = SessionTokenManager(
      storage: InMemorySessionStorage()..value = testTokenPair().toJson(),
      refresher: (_) async => testTokenPair(),
    );
    final repository = IamAccountRepository(api);
    final setup = await repository.resetTotp(currentPassword: 'Old#Pass2026');
    final codes = await repository.confirmTotpReset(factorId: setup.factorId, code: '123456');
    expect(codes.requiresReauthentication, isTrue);
    expect(adapter.requests[0].body, {'currentPassword': 'Old#Pass2026'});
    expect(adapter.requests[1].body, {'factorId': 'new-factor', 'code': '123456'});
    expect(adapter.requests.every((r) => r.authorization == 'Bearer test-access'), isTrue);
  });

  testWidgets('replaces TOTP on the security screen and preserves the pending factor on failure', (
    tester,
  ) async {
    account.status = MfaStatus(
      enabled: true,
      factorType: 'TOTP',
      verifiedAt: DateTime(2026, 10, 1),
      recoveryCodesRemaining: 8,
      requiredByPolicy: false,
    );
    var attempts = 0;
    account.onConfirmReset = (_, _) async {
      if (++attempts == 1) {
        throw const AppFailure(
          FailureCategory.unauthorized,
          code: 'MFA_INVALID_CODE',
          statusCode: 401,
        );
      }
      return const RecoveryCodes(codes: ['AAAA-BBBB-CCCC-DDDD'], requiresReauthentication: true);
    };
    await _openAccount(tester, account, session);
    await _openTile(tester, 'Xác thực hai lớp');
    await tester.enterText(_field('Mật khẩu hiện tại *'), 'Old#Pass2026');
    final start = find.widgetWithText(OutlinedButton, 'Thay ứng dụng xác thực');
    await tester.scrollUntilVisible(start, 120, scrollable: pageScrollable.first);
    await tester.pumpAndSettle();
    await tester.tap(start);
    await tester.pumpAndSettle();
    await tester.enterText(_field('Mã xác thực 6 số *'), '123456');
    final confirm = find.widgetWithText(FilledButton, 'Xác nhận thay ứng dụng');
    await tester.scrollUntilVisible(confirm, 120, scrollable: pageScrollable.first);
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(find.text('JBSW Y3DP EHPK 3PXP'), findsOneWidget);
    expect(session.discardCalls, 0);
    await tester.enterText(_field('Mã xác thực 6 số *'), '654321');
    await tester.scrollUntilVisible(confirm, 120, scrollable: pageScrollable.first);
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(
      account.calls,
      containsAllInOrder([
        'resetTotp',
        'confirmTotpReset:replacement-1:123456',
        'confirmTotpReset:replacement-1:654321',
      ]),
    );
    expect(account.calls.where((c) => c.startsWith('confirmTotp:')), isEmpty);
    expect(find.text('AAAA-BBBB-CCCC-DDDD'), findsOneWidget);
    final saved = find.text('Tôi đã lưu các mã khôi phục');
    await tester.scrollUntilVisible(saved, 120, scrollable: pageScrollable.first);
    await tester.pumpAndSettle();
    await tester.tap(saved);
    await tester.pumpAndSettle();
    final login = find.widgetWithText(FilledButton, 'Đăng nhập lại');
    await tester.scrollUntilVisible(login, 120, scrollable: pageScrollable.first);
    await tester.pumpAndSettle();
    await tester.tap(login);
    await tester.pumpAndSettle();
    expect(session.discardCalls, 1);
  });

  test('recent MFA can be renewed while keeping the same pending replacement', () async {
    final cubit = TwoFactorCubit(account);
    addTearDown(cubit.close);
    account.onConfirmReset = (_, _) async => throw const AppFailure(
      FailureCategory.unauthorized,
      code: 'MFA_REAUTHENTICATION_REQUIRED',
      statusCode: 401,
    );
    account.onReverify = (_) async {};
    await cubit.startReset('Old#Pass2026');
    await cubit.confirm('123456');
    expect(cubit.state.needsReverify, isTrue);
    expect(cubit.state.setup?.factorId, 'replacement-1');
    await cubit.reverify('654321');
    expect(cubit.state.needsReverify, isFalse);
    expect(cubit.state.setup?.factorId, 'replacement-1');
    expect(cubit.state.replacingAuthenticator, isTrue);
    cubit.cancelSetup();
    expect(cubit.state.setup, isNull);
    expect(cubit.state.replacingAuthenticator, isFalse);
    await cubit.confirm('123456');
    expect(account.calls.where((c) => c.startsWith('confirmTotpReset:')).length, 1);
  });

  test('a business 401 from IAM neither refreshes nor ends the session', () async {
    var refreshes = 0;
    var lost = false;
    final adapter = FakeHttpAdapter({
      'POST /iam/api/accounts/me/mfa/totp/setup': (_) =>
          (401, {'code': 'CURRENT_PASSWORD_INVALID'}),
    });
    final api = ApiClient(baseUrl: 'http://gateway.test', dio: Dio()..httpClientAdapter = adapter);
    final tokens = SessionTokenManager(
      storage: InMemorySessionStorage()..value = testTokenPair().toJson(),
      refresher: (_) async {
        refreshes++;
        return testTokenPair();
      },
    );
    tokens.authenticationLost.listen((_) => lost = true);
    api.tokens = tokens;

    await expectLater(
      IamAccountRepository(api).setupTotp(currentPassword: 'wrong'),
      throwsA(isA<AppFailure>().having((f) => f.code, 'code', 'CURRENT_PASSWORD_INVALID')),
    );
    await Future<void>.delayed(Duration.zero);
    expect(refreshes, 0);
    expect(lost, isFalse);
    expect(adapter.requests, hasLength(1));
  });

  testWidgets('edits the profile and reflects it in the account hub', (tester) async {
    account.onUpdateProfile = (name, phone) async => AuthAccount(
      id: _owner.id,
      email: _owner.email,
      displayName: name,
      phone: phone,
      status: AccountStatus.active,
      emailVerifiedAt: null,
      createdAt: null,
    );
    await _openAccount(tester, account, session);

    await _openTile(tester, 'Hồ sơ cá nhân');
    await tester.enterText(_field('Họ và tên *'), 'Trần Thị Bình');
    await tester.enterText(_field('Số điện thoại'), '0901234567');
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Lưu thay đổi'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Lưu thay đổi'));
    await tester.pumpAndSettle();

    expect(account.calls, contains('updateProfile'));
    expect(find.text('Đã lưu thông tin hồ sơ.'), findsOneWidget);
    final name = find.text('Trần Thị Bình');
    await tester.scrollUntilVisible(name, -120, scrollable: pageScrollable.first);
    await tester.pumpAndSettle();
    expect(name, findsOneWidget);
  });

  testWidgets('changing the password ends the local session and returns to login', (tester) async {
    account.onChangePassword = (_, _) async {};
    await _openAccount(tester, account, session);

    await _openTile(tester, 'Đổi mật khẩu');
    await tester.enterText(_field('Mật khẩu hiện tại *'), 'Old#Pass2026');
    await tester.enterText(_field('Mật khẩu mới *'), 'New#Pass2026');
    await tester.enterText(_field('Nhập lại mật khẩu mới *'), 'New#Pass2026');
    final submit = find.widgetWithText(FilledButton, 'Đổi mật khẩu');
    await tester.scrollUntilVisible(submit, 120, scrollable: pageScrollable.first);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(session.discardCalls, 1);
    expect(find.textContaining('Thông tin bảo mật đã thay đổi'), findsOneWidget);
  });

  testWidgets('lists active sessions and revokes another one after confirmation', (tester) async {
    account.sessionList = [
      testSession(id: 'current', current: true, deviceName: 'Điện thoại này'),
      testSession(id: 'other', deviceName: 'Máy tính văn phòng'),
    ];
    await _openAccount(tester, account, session);

    await _openTile(tester, 'Phiên đăng nhập');
    expect(find.text('Phiên này'), findsOneWidget);
    expect(find.text('Kết thúc phiên'), findsOneWidget); // only for the other session

    await tapVisible(tester, find.text('Kết thúc phiên'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Kết thúc phiên'));
    await tester.pumpAndSettle();

    expect(account.calls, contains('revokeSession:other'));
    expect(find.text('Máy tính văn phòng'), findsNothing);
  });

  testWidgets('enables TOTP, shows recovery codes once, then requires signing in again', (
    tester,
  ) async {
    await _openAccount(tester, account, session);

    await _openTile(tester, 'Xác thực hai lớp');
    await tester.enterText(_field('Mật khẩu hiện tại *'), 'Old#Pass2026');
    await scrollAndTap(
      tester,
      find.widgetWithText(FilledButton, 'Bắt đầu thiết lập'),
      pageScrollable.first,
    );
    await tester.pumpAndSettle();
    expect(find.text('JBSW Y3DP EHPK 3PXP'), findsOneWidget);

    await tester.enterText(_field('Mã xác thực 6 số *'), '123456');
    final confirm = find.widgetWithText(FilledButton, 'Xác nhận và bật');
    await tester.scrollUntilVisible(confirm, 120, scrollable: pageScrollable.first);
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await tester.pumpAndSettle();

    expect(account.calls, contains('confirmTotp:factor-1:123456'));
    expect(find.text('AAAA-BBBB-CCCC-DDDD'), findsOneWidget);
    final saved = find.text('Tôi đã lưu các mã khôi phục');
    await tester.scrollUntilVisible(saved, 120, scrollable: pageScrollable.first);
    await tester.pumpAndSettle();
    await tester.tap(saved);
    await tester.pumpAndSettle();
    final relogin = find.widgetWithText(FilledButton, 'Đăng nhập lại');
    await tester.scrollUntilVisible(relogin, 120, scrollable: pageScrollable.first);
    await tester.pumpAndSettle();
    await tester.tap(relogin);
    await tester.pumpAndSettle();

    expect(session.discardCalls, 1);
    expect(find.textContaining('Thông tin bảo mật đã thay đổi'), findsOneWidget);
  });

  testWidgets('asks for a fresh TOTP code when IAM requires recent MFA', (tester) async {
    account.status = MfaStatus(
      enabled: true,
      factorType: 'TOTP',
      verifiedAt: DateTime(2026, 10, 1),
      recoveryCodesRemaining: 8,
      requiredByPolicy: false,
    );
    account.onDisable = (_) async => throw const AppFailure(
      FailureCategory.unauthorized,
      code: 'MFA_REAUTHENTICATION_REQUIRED',
      statusCode: 401,
    );
    account.onReverify = (_) async {};
    await _openAccount(tester, account, session);

    await _openTile(tester, 'Xác thực hai lớp');
    await tester.enterText(_field('Mật khẩu hiện tại *'), 'Old#Pass2026');
    final disable = find.text('Tắt xác thực hai lớp');
    await tester.scrollUntilVisible(disable, 120, scrollable: pageScrollable.first);
    await tester.pumpAndSettle();
    await tester.tap(disable);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Tắt xác thực hai lớp'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Vui lòng xác minh lại'), findsOneWidget);
    await tester.enterText(_field('Mã xác thực 6 số *'), '654321');
    await tester.tap(find.widgetWithText(FilledButton, 'Xác minh'));
    await tester.pumpAndSettle();

    expect(account.calls, containsAllInOrder(['disableTotp', 'reverify:654321']));
    expect(session.discardCalls, 0); // still signed in until the action succeeds
  });

  testWidgets('account self-service stays reachable with an unresolved access context', (
    tester,
  ) async {
    await _openAccount(tester, account, session, access: const UnresolvedAccess());

    expect(find.text('Tài khoản của tôi'), findsWidgets);
    expect(find.text('Hồ sơ cá nhân'), findsOneWidget);
    expect(find.text('Trang chủ'), findsNothing); // no Business navigation
  });
}
