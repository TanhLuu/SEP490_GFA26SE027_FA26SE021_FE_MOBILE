import 'package:bizconnect_mobile/app/app.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/auth/domain/auth_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

const _password = 'Sample#Pass2026';

Future<void> _pumpApp(
  WidgetTester tester,
  FakeAuthRepository repository,
  FakeSessionGateway session,
) async {
  // A small phone viewport: any layout overflow fails the test.
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(BizConnectApp(authRepository: repository, session: session));
  await tester.pumpAndSettle();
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

  testWidgets('shows field validation without calling IAM', (tester) async {
    await _pumpApp(tester, repository, session);

    await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
    await tester.pumpAndSettle();

    expect(find.text('Vui lòng nhập email.'), findsOneWidget);
    expect(find.text('Vui lòng nhập mật khẩu.'), findsOneWidget);
    expect(repository.loginCalls, isEmpty);
  });

  testWidgets('signs in to the account home and signs out back to login', (tester) async {
    repository.onLogin = (_, _) async => LoginSucceeded(testTokenPair());
    await _pumpApp(tester, repository, session);

    await _submitLogin(tester);

    expect(repository.loginCalls, ['owner@example.com']);
    expect(session.established, hasLength(1));
    expect(find.text('Tài khoản của tôi'), findsOneWidget);
    expect(find.text('owner@example.com'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Đăng xuất'));
    await tester.pumpAndSettle();

    expect(session.logoutCalls, 1);
    expect(find.text('Bạn đã đăng xuất.'), findsOneWidget);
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

  testWidgets('completes the MFA challenge before reaching the account home', (tester) async {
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
    expect(find.text('Tài khoản của tôi'), findsOneWidget);
  });

  testWidgets('keeps admin accounts out of the Business Owner app', (tester) async {
    repository.onLogin = (_, _) async => const LoginNeedsMfaEnrollment();
    await _pumpApp(tester, repository, session);

    await _submitLogin(tester, email: 'admin@example.com');

    expect(find.textContaining('chỉ dành cho Chủ doanh nghiệp'), findsOneWidget);
    expect(find.text('Đăng nhập'), findsWidgets);
    expect(session.established, isEmpty);
  });
}
