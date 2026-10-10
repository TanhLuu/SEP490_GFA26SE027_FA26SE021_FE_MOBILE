import 'package:bizconnect_mobile/app/router/app_router.dart';
import 'package:bizconnect_mobile/core/auth/session_gateway.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/auth/domain/auth_repository.dart';
import 'package:bizconnect_mobile/features/auth/domain/password_reset_link.dart';
import 'package:bizconnect_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../helpers/fakes.dart';

void main() {
  final token = 'A' * 43;
  test('extracts only a single well-formed token from the existing reset URL', () {
    expect(passwordResetTokenFromLink('https://web.example/reset-password?token=$token'), token);
    for (final link in [
      token,
      'https://web.example/verify-email?token=$token',
      'https://web.example/reset-password?token=bad',
      'https://web.example/reset-password?token=$token&token=$token',
      'javascript:alert(1)',
      'https://web.example/reset-password?token=%ZZ',
      'https://web.example/reset-password?token=%FF',
    ]) {
      expect(passwordResetTokenFromLink(link), isNull);
    }
    expect(resolveRedirect(const AuthState.unknown(), '/reset-password'), isNull);
    expect(resolveRedirect(AuthState.mfaChallenge(testChallenge()), '/reset-password'), isNull);
  });
  testWidgets(
    'incoming reset link survives restoration, hides the token field and retries a failed request',
    (tester) async {
      final repository = FakeAuthRepository();
      final session = FakeSessionGateway();
      var calls = 0;
      repository.onResetPassword = (actual, password) async {
        expect(actual, token);
        expect(password, 'New#Pass2026');
        if (++calls == 1) {
          throw const AppFailure(
            FailureCategory.validation,
            code: 'VALIDATION_ERROR',
            statusCode: 400,
          );
        }
      };
      final auth = AuthBloc(session: session);
      final router = createAppRouter(auth);
      addTearDown(router.dispose);
      addTearDown(auth.close);
      router.go('/reset-password?token=$token');
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider<AuthRepository>.value(value: repository),
            RepositoryProvider<SessionGateway>.value(value: session),
          ],
          child: BlocProvider.value(
            value: auth,
            child: MaterialApp.router(routerConfig: router),
          ),
        ),
      );
      await tester.pumpAndSettle();
      auth.add(const AuthStarted());
      await tester.pumpAndSettle();
      expect(find.text('Mã đặt lại mật khẩu'), findsNothing);
      expect(find.textContaining(token), findsNothing);
      expect(find.text('Liên kết đặt lại mật khẩu'), findsNothing);
      await tester.enterText(find.widgetWithText(TextFormField, 'Mật khẩu mới *'), 'New#Pass2026');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nhập lại mật khẩu mới *'),
        'New#Pass2026',
      );
      final submit = find.widgetWithText(FilledButton, 'Đặt lại mật khẩu');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(calls, 1);
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(calls, 2);
      expect(find.text('Tạo mật khẩu mới'), findsNothing);
      expect(find.text('Đăng nhập'), findsWidgets);
    },
  );
  testWidgets('the reset screen extracts the email link instead of asking for a raw code', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    final session = FakeSessionGateway();
    var calls = 0;
    repository.onResetPassword = (actual, password) async {
      expect(actual, token);
      expect(password, 'New#Pass2026');
      calls++;
      throw const AppFailure(FailureCategory.validation, code: 'VALIDATION_ERROR', statusCode: 400);
    };
    final auth = AuthBloc(session: session);
    final router = createAppRouter(auth);
    addTearDown(router.dispose);
    addTearDown(auth.close);
    router.go('/reset-password');
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AuthRepository>.value(value: repository),
          RepositoryProvider<SessionGateway>.value(value: session),
        ],
        child: BlocProvider.value(
          value: auth,
          child: MaterialApp.router(routerConfig: router),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final link = find.widgetWithText(TextFormField, 'Liên kết đặt lại mật khẩu *');
    await tester.enterText(link, 'https://web.example/reset-password?token=$token');
    await tester.enterText(find.widgetWithText(TextFormField, 'Mật khẩu mới *'), 'New#Pass2026');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nhập lại mật khẩu mới *'),
      'New#Pass2026',
    );
    final submit = find.widgetWithText(FilledButton, 'Đặt lại mật khẩu');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(
      tester.widget<TextFormField>(link).controller?.text,
      'https://web.example/reset-password?token=$token',
    );
    expect(find.text('Mã đặt lại mật khẩu'), findsNothing);
  });
}
