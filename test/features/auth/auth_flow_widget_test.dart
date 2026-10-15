import 'package:bizconnect_mobile/app/app.dart';
import 'package:bizconnect_mobile/core/auth/access_context.dart';
import 'package:bizconnect_mobile/core/auth/session_gateway.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/auth/domain/auth_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

const _password = 'Sample#Pass2026';

Future<void> _pumpApp(
  WidgetTester tester,
  FakeAuthRepository repository,
  FakeSessionGateway session, {
  bool openLogin = true,
}) async {
  // A small phone viewport: any layout overflow fails the test.
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    BizConnectApp(
      authRepository: repository,
      accountRepository: FakeAccountRepository(),
      session: session,
    ),
  );
  await tester.pumpAndSettle();
  // Signed-out start is the Welcome screen; most flows continue from its login action.
  if (openLogin) {
    await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
    await tester.pumpAndSettle();
  }
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<void> _submitLogin(WidgetTester tester, {String email = 'Owner@Example.com'}) async {
  await tester.enterText(_field('Email *'), email);
  await tester.enterText(_field('Mật khẩu *'), _password);
  await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
  await tester.pumpAndSettle();
}

void main() {
  late FakeAuthRepository repository;
  late FakeSessionGateway session;

  setUp(() {
    repository = FakeAuthRepository();
    session = FakeSessionGateway();
  });

  testWidgets('starts signed-out visitors on Welcome and opens login from it', (tester) async {
    await _pumpApp(tester, repository, session, openLogin: false);

    expect(find.text('Kết nối doanh nghiệp.\nMở rộng cơ hội.'), findsOneWidget);
    expect(_field('Email *'), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
    await tester.pumpAndSettle();

    expect(_field('Email *'), findsOneWidget);
    expect(_field('Mật khẩu *'), findsOneWidget);
  });

  testWidgets('opens registration from Welcome', (tester) async {
    await _pumpApp(tester, repository, session, openLogin: false);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Tạo tài khoản'));
    await tester.pumpAndSettle();

    expect(_field('Họ và tên *'), findsOneWidget);
  });

  testWidgets('skips Welcome when a Business Owner session is restored', (tester) async {
    session.restored = SessionContext(
      account: testAccount,
      access: resolvedAccess(SystemRole.businessOwner),
    );
    await _pumpApp(tester, repository, session, openLogin: false);

    expect(find.text('Xin chào, ${testAccount.displayName}'), findsOneWidget);
    expect(find.text('Kết nối doanh nghiệp.\nMở rộng cơ hội.'), findsNothing);
  });

  testWidgets('shows field validation without calling IAM', (tester) async {
    await _pumpApp(tester, repository, session);

    await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
    await tester.pumpAndSettle();

    expect(find.text('Vui lòng nhập email.'), findsOneWidget);
    expect(find.text('Vui lòng nhập mật khẩu.'), findsOneWidget);
    expect(repository.loginCalls, isEmpty);
  });

  testWidgets('signs a resolved BUSINESS_OWNER into the business home and out again', (
    tester,
  ) async {
    session.access = resolvedAccess(SystemRole.businessOwner);
    repository.onLogin = (_, _) async => LoginSucceeded(testTokenPair());
    await _pumpApp(tester, repository, session);

    await _submitLogin(tester);

    expect(repository.loginCalls, ['owner@example.com']);
    expect(find.text('Xin chào, ${testAccount.displayName}'), findsOneWidget);

    await tester.tap(find.text('Tài khoản'));
    await tester.pumpAndSettle();
    expect(find.text('owner@example.com'), findsOneWidget);

    final logout = find.widgetWithText(FilledButton, 'Đăng xuất');
    await tester.scrollUntilVisible(logout, 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(logout);
    await tester.pumpAndSettle();

    expect(session.logoutCalls, 1);
    expect(find.text('Bạn đã đăng xuất.'), findsOneWidget);
  });

  for (final role in [SystemRole.superAdmin, SystemRole.associationAdmin]) {
    testWidgets('shows the Web-only notice for a resolved ${role.code}', (tester) async {
      session.access = resolvedAccess(role);
      repository.onLogin = (_, _) async => LoginSucceeded(testTokenPair());
      await _pumpApp(tester, repository, session);

      await _submitLogin(tester);

      expect(find.text('Loại tài khoản này dùng trên BizConnect Web'), findsOneWidget);
      expect(find.text('Trang chủ'), findsNothing);
    });
  }

  testWidgets('shows the neutral access-unavailable state for an unresolved context', (
    tester,
  ) async {
    repository.onLogin = (_, _) async => LoginSucceeded(testTokenPair());
    await _pumpApp(tester, repository, session);

    await _submitLogin(tester);

    expect(find.text('Ngữ cảnh truy cập ứng dụng chưa khả dụng'), findsOneWidget);
    expect(find.text('Loại tài khoản này dùng trên BizConnect Web'), findsNothing);
    expect(find.text('Trang chủ'), findsNothing);
  });

  testWidgets('presents an IAM credential error and clears the password', (tester) async {
    repository.onLogin = (_, _) async => throw const AppFailure(
      FailureCategory.unauthorized,
      code: 'INVALID_CREDENTIALS',
      statusCode: 401,
    );
    await _pumpApp(tester, repository, session);

    await _submitLogin(tester);

    expect(find.text('Email hoặc mật khẩu không đúng.'), findsOneWidget);
    final password = tester.widget<TextFormField>(_field('Mật khẩu *'));
    expect(password.controller?.text, isEmpty);
    expect(session.established, isEmpty);
  });

  testWidgets('completes the MFA challenge before entering the business home', (tester) async {
    session.access = resolvedAccess(SystemRole.businessOwner);
    repository.onLogin = (_, _) async => LoginNeedsMfa(testChallenge());
    repository.onVerifyMfaCode = (code) async => testTokenPair(access: 'mfa-$code');
    await _pumpApp(tester, repository, session);

    await _submitLogin(tester);
    expect(find.text('Xác thực hai lớp'), findsOneWidget);
    expect(session.established, isEmpty);

    await tester.enterText(_field('Mã xác thực 6 số *'), '123456');
    await tester.tap(find.widgetWithText(FilledButton, 'Xác minh'));
    await tester.pumpAndSettle();

    expect(session.established.single.accessToken, 'mfa-123456');
    expect(find.text('Xin chào, ${testAccount.displayName}'), findsOneWidget);
  });

  testWidgets('asks for MFA enrollment on Web without assuming a role', (tester) async {
    repository.onLogin = (_, _) async => const LoginNeedsMfaEnrollment();
    await _pumpApp(tester, repository, session);

    await _submitLogin(tester, email: 'someone@example.com');

    expect(find.textContaining('thiết lập xác thực hai lớp trên BizConnect Web'), findsOneWidget);
    expect(find.text('Loại tài khoản này dùng trên BizConnect Web'), findsNothing);
    expect(session.established, isEmpty);
  });
  testWidgets(
    'changes the initial password without establishing a session and preserves a failed draft',
    (tester) async {
      repository.onLogin = (_, _) async =>
          LoginNeedsInitialPassword('challenge', DateTime.utc(2030));
      var fail = true;
      repository.onInitialPassword = (token, password) async {
        expect(token, 'challenge');
        expect(password, 'New#Pass2026');
        if (fail) throw const AppFailure(FailureCategory.validation, code: 'PASSWORD_UNCHANGED');
      };
      await _pumpApp(tester, repository, session);
      await _submitLogin(tester);
      expect(find.text('Đổi mật khẩu lần đầu'), findsOneWidget);
      expect(session.established, isEmpty);
      await tester.enterText(_field('Mật khẩu mới *'), 'New#Pass2026');
      await tester.enterText(_field('Nhập lại mật khẩu mới *'), 'New#Pass2026');
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Lưu mật khẩu mới'));
      await tester.tap(find.widgetWithText(FilledButton, 'Lưu mật khẩu mới'));
      await tester.pumpAndSettle();
      expect(find.text('Mật khẩu mới phải khác mật khẩu tạm.'), findsOneWidget);
      expect(
        tester.widget<TextFormField>(_field('Mật khẩu mới *')).controller!.text,
        'New#Pass2026',
      );
      fail = false;
      await tester.tap(find.widgetWithText(FilledButton, 'Lưu mật khẩu mới'));
      await tester.pumpAndSettle();
      expect(find.text('Đổi mật khẩu lần đầu'), findsNothing);
      expect(tester.widget<TextFormField>(_field('Mật khẩu *')).controller!.text, isEmpty);
      expect(session.established, isEmpty);
    },
  );
}
