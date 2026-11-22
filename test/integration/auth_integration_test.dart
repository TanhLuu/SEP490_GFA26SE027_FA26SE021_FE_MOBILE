import 'dart:async';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/auth/auth_models.dart';
import 'package:bizconnect_mobile/core/auth/access_context.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/network/iam_paths.dart';
import 'package:bizconnect_mobile/core/storage/session_storage.dart';
import 'package:bizconnect_mobile/features/auth/presentation/auth_route_paths.dart';
import 'package:bizconnect_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'test_app.dart';
import 'widget_driver.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TestApp app;
  tearDown(() {
    app.gateway.assertDone();
    app.dispose();
  });

  testWidgets(
    'MOB-INT-AUTH-001 login uses the real repository/session and routes with IAM company access',
    (tester) async {
      app = TestApp();
      app.loginReplies();
      await mountLogin(tester, app);
      await signIn(tester);
      await tester.pump();
      await pumpUntil(tester, () => find.text('Owner: Integration Owner').evaluate().isNotEmpty);
      expect(app.gateway.requests.first.body, containsPair('email', 'owner@example.com'));
      expect(app.gateway.requests.first.authorization, isNull);
      expect(
        app.gateway.requests.skip(1).every((r) => r.authorization == 'Bearer access-a'),
        isTrue,
      );
      expect(find.text('Company: company-a'), findsOneWidget);
      expect((await SecureSessionStorage().read())?['refreshToken'], 'refresh-a');
    },
  );

  testWidgets(
    'MOB-INT-AUTH-002 invalid credentials stay on login and do not create or refresh tokens',
    (tester) async {
      app = TestApp();
      app.gateway.reply('POST', IamPaths.login, {'code': 'INVALID_CREDENTIALS'}, status: 401);
      await mountLogin(tester, app);
      await signIn(tester);
      await pumpUntil(tester, () => find.textContaining('không đúng').evaluate().isNotEmpty);
      expect(app.auth.state.status, AuthStatus.unauthenticated);
      expect(await SecureSessionStorage().read(), isNull);
      expect(
        tester.widget<TextFormField>(find.byType(TextFormField).at(1)).controller!.text,
        isEmpty,
      );
    },
  );

  testWidgets(
    'MOB-INT-AUTH-003 a restored IAM administration context opens only the Web-only route',
    (tester) async {
      app = TestApp();
      await app.tokens.save(TokenPair.fromJson(app.tokenBody()));
      app.accountReplies(superAdmin: true);
      await tester.pumpWidget(app.widget());
      app.auth.add(const AuthStarted());
      await pumpUntil(
        tester,
        () => app.router.routeInformationProvider.value.uri.path == AuthRoutePaths.webOnly,
      );
      expect(find.text('Owner: Integration Owner'), findsNothing);
      expect(
        app.auth.state.access,
        isA<ResolvedAccess>().having((x) => x.role, 'role', SystemRole.superAdmin),
      );
    },
  );

  testWidgets(
    'MOB-INT-AUTH-004 missing IAM company access never manufactures an operational company scope',
    (tester) async {
      app = TestApp();
      app.loginReplies(company: null);
      await mountLogin(tester, app);
      await signIn(tester);
      await tester.pump();
      await pumpUntil(
        tester,
        () =>
            app.router.routeInformationProvider.value.uri.path == AuthRoutePaths.accessUnavailable,
      );
      expect(app.auth.state.access, isA<UnresolvedAccess>());
      expect(find.text('Company: company-a'), findsNothing);
    },
  );

  test(
    'MOB-INT-AUTH-005 concurrent HTTP session challenges share one token rotation and retry with the new token',
    () async {
      app = TestApp();
      await app.tokens.save(TokenPair.fromJson(app.tokenBody()));
      app.gateway.reply('GET', IamPaths.myAccount, {'code': 'UNAUTHORIZED'}, status: 401);
      app.gateway.reply('GET', IamPaths.myAccount, {'code': 'UNAUTHORIZED'}, status: 401);
      final refresh = Completer<Object?>();
      app.gateway.expectReply('POST', IamPaths.refresh, () => refresh.future);
      app.gateway.reply('GET', IamPaths.myAccount, TestApp.profile);
      app.gateway.reply('GET', IamPaths.myAccount, TestApp.profile);
      final reads = Future.wait([
        app.api.get(IamPaths.myAccount, authenticated: true),
        app.api.get(IamPaths.myAccount, authenticated: true),
      ]);
      for (var i = 0; i < 100 && app.gateway.requests.length < 3; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(app.gateway.requests.where((r) => r.uri.path == IamPaths.refresh), hasLength(1));
      refresh.complete(app.tokenBody('b'));
      expect(await reads, [TestApp.profile, TestApp.profile]);
      expect(
        app.gateway.requests.skip(3).every((r) => r.authorization == 'Bearer access-b'),
        isTrue,
      );
      expect((await SecureSessionStorage().read())?['refreshToken'], 'refresh-b');
    },
  );

  testWidgets(
    'MOB-INT-AUTH-006 a rejected refresh removes tokens and moves the protected UI back to login',
    (tester) async {
      app = TestApp();
      app.loginReplies();
      await mountLogin(tester, app);
      await signIn(tester);
      await pumpUntil(tester, () => find.text('Owner: Integration Owner').evaluate().isNotEmpty);
      app.gateway.reply('GET', IamPaths.myAccount, {'code': 'UNAUTHORIZED'}, status: 401);
      app.gateway.reply('POST', IamPaths.refresh, {'code': 'INVALID_REFRESH_TOKEN'}, status: 401);
      Object? failure;
      var finished = false;
      final request = app.api
          .get(IamPaths.myAccount, authenticated: true)
          .then<void>(
            (_) {
              finished = true;
            },
            onError: (Object error) {
              failure = error;
              finished = true;
            },
          );
      await pumpUntil(
        tester,
        () => finished && find.widgetWithText(FilledButton, 'Đăng nhập').evaluate().isNotEmpty,
      );
      await request;
      expect(
        failure,
        isA<AppFailure>().having((x) => x.category, 'category', FailureCategory.unauthorized),
      );
      expect(await SecureSessionStorage().read(), isNull);
    },
  );

  testWidgets(
    'MOB-INT-AUTH-007 restore refreshes persisted credentials and re-discovers the current company from IAM',
    (tester) async {
      app = TestApp();
      await app.tokens.save(TokenPair.fromJson(app.tokenBody()));
      app.now = app.now.add(const Duration(minutes: 11));
      app.gateway.reply('POST', IamPaths.refresh, app.tokenBody('b'));
      app.accountReplies(company: 'company-b');
      await tester.pumpWidget(app.widget());
      app.auth.add(const AuthStarted());
      await pumpUntil(tester, () => find.text('Company: company-b').evaluate().isNotEmpty);
      expect(app.gateway.requests.first.body, {'refreshToken': 'refresh-a'});
      expect(
        app.gateway.requests.skip(1).every((r) => r.authorization == 'Bearer access-b'),
        isTrue,
      );
      expect((await SecureSessionStorage().read())?['refreshToken'], 'refresh-b');
    },
  );
  testWidgets(
    'MOB-INT-AUTH-008 logout removes local authority despite an unavailable IAM endpoint',
    (tester) async {
      app = TestApp();
      app.loginReplies();
      await mountLogin(tester, app);
      await signIn(tester);
      await pumpUntil(tester, () => find.text('Owner: Integration Owner').evaluate().isNotEmpty);
      await tester.pumpAndSettle();
      app.gateway.expectReply(
        'POST',
        IamPaths.logout,
        () => null,
        failure: DioExceptionType.connectionError,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Logout'));
      await pumpUntil(
        tester,
        () => find.widgetWithText(FilledButton, 'Đăng nhập').evaluate().isNotEmpty,
      );
      expect(await SecureSessionStorage().read(), isNull);
      expect(app.auth.state.access, isNull);
    },
  );
  testWidgets('MOB-INT-AUTH-009 an HTTP MFA challenge changes route without creating a session', (
    tester,
  ) async {
    app = TestApp();
    app.gateway.reply('POST', IamPaths.login, {
      'authenticationStatus': 'MFA_REQUIRED',
      'mfaChallengeToken': 'challenge-a',
      'challengeExpiresAt': app.now.add(const Duration(minutes: 5)).toIso8601String(),
      'availableMethods': ['TOTP'],
    });
    await mountLogin(tester, app);
    await signIn(tester);
    await pumpUntil(tester, () => find.text('MFA challenge').evaluate().isNotEmpty);
    expect(app.auth.state.status, AuthStatus.mfaChallenge);
    expect(app.auth.state.challenge?.challengeToken, 'challenge-a');
    expect(await SecureSessionStorage().read(), isNull);
  });

  testWidgets(
    'MOB-INT-AUTH-010 expired refresh credentials clear the guarded UI before any HTTP read',
    (tester) async {
      app = TestApp();
      app.loginReplies();
      await mountLogin(tester, app);
      await signIn(tester);
      await pumpUntil(tester, () => find.text('Owner: Integration Owner').evaluate().isNotEmpty);
      final count = app.gateway.requests.length;
      app.now = app.now.add(const Duration(days: 2));
      Object? failure;
      final request = app.api
          .get(IamPaths.myAccount, authenticated: true)
          .then<void>(
            (_) {},
            onError: (Object error) {
              failure = error;
            },
          );
      await pumpUntil(
        tester,
        () => find.widgetWithText(FilledButton, 'Đăng nhập').evaluate().isNotEmpty,
      );
      await request;
      expect(
        failure,
        isA<AppFailure>().having((x) => x.category, 'category', FailureCategory.unauthorized),
      );
      expect(app.gateway.requests, hasLength(count));
      expect(await SecureSessionStorage().read(), isNull);
    },
  );
}
