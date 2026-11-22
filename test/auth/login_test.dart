import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/auth/session_gateway.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/auth/domain/auth_repository.dart';
import 'package:bizconnect_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:bizconnect_mobile/features/auth/presentation/bloc/sign_in_outcome.dart';
import 'package:bizconnect_mobile/features/auth/presentation/bloc/login_bloc.dart';
import 'package:bizconnect_mobile/core/bloc/submission_bloc.dart';
import 'package:bizconnect_mobile/features/auth/presentation/pages/login_page.dart';
import '../support/fakes.dart';

void main() {
  late FakeAuthRepository repository;
  late FakeSession session;
  setUp(() {
    repository = FakeAuthRepository();
    session = FakeSession();
  });
  tearDown(() async {
    await session.lost.close();
  });
  Future<void> mount(WidgetTester tester) async {
    final auth = AuthBloc(session: session);
    addTearDown(() => auth.close().ignore());
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AuthRepository>.value(value: repository),
          RepositoryProvider<SessionGateway>.value(value: session),
        ],
        child: BlocProvider.value(
          value: auth,
          child: const MaterialApp(home: LoginPage()),
        ),
      ),
    );
  }

  testWidgets('MOB-AUTH-001 [A] empty form shows errors without calling IAM', (tester) async {
    await mount(tester);
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Đăng nhập'));
    await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
    await tester.pump();
    expect(find.text('Vui lòng nhập email.'), findsOneWidget);
    expect(find.text('Vui lòng nhập mật khẩu.'), findsOneWidget);
    expect(repository.loginCalls, 0);
  });
  testWidgets('MOB-AUTH-002 [A] invalid credentials clear password and show feedback', (
    tester,
  ) async {
    repository.onLogin = (_, _) async =>
        throw const AppFailure(FailureCategory.unauthorized, code: 'INVALID_CREDENTIALS');
    await mount(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'Owner@Example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'fixture-password');
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Đăng nhập'));
    await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
    await tester.pumpAndSettle();
    expect(repository.email, 'owner@example.com');
    expect(session.establishCalls, 0);
    expect(
      tester.widget<TextFormField>(find.byType(TextFormField).at(1)).controller!.text,
      isEmpty,
    );
    expect(find.textContaining('không đúng'), findsWidgets);
  });
  testWidgets('MOB-AUTH-003 [B] login fits a narrow phone with keyboard visible', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetViewInsets);
    await mount(tester);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Đăng nhập'));
    expect(tester.takeException(), isNull);
  });
  test('MOB-AUTH-004 [N] successful login establishes the returned session', () async {
    repository.onLogin = (_, _) async => LoginSucceeded(tokenPair);
    final bloc = LoginBloc(repository: repository, session: session);
    addTearDown(() => bloc.close().ignore());
    bloc.add(const LoginSubmitted(email: ' Owner@Example.com ', password: 'fixture-password'));
    await pumpEventQueue();
    expect(repository.email, 'owner@example.com');
    expect(bloc.state.result, isA<SignedIn>());
    expect(session.establishCalls, 1);
  });
  test('MOB-AUTH-005 [A] MFA enrollment requirement never establishes a mobile session', () async {
    repository.onLogin = (_, _) async => const LoginNeedsMfaEnrollment();
    final bloc = LoginBloc(repository: repository, session: session);
    addTearDown(() => bloc.close().ignore());
    bloc.add(const LoginSubmitted(email: 'owner@example.com', password: 'fixture-password'));
    await pumpEventQueue();
    expect(bloc.state.result, isA<MfaEnrollmentOnWeb>());
    expect(session.establishCalls, 0);
  });
  test('MOB-AUTH-006 [A] duplicate submission while pending sends only one request', () async {
    final pending = Completer<LoginResult>();
    repository.onLogin = (_, _) => pending.future;
    final bloc = LoginBloc(repository: repository, session: session);
    addTearDown(() => bloc.close().ignore());
    bloc.add(const LoginSubmitted(email: 'owner@example.com', password: 'fixture-password'));
    bloc.add(const LoginSubmitted(email: 'owner@example.com', password: 'fixture-password'));
    await pumpEventQueue();
    expect(repository.loginCalls, 1);
    expect(bloc.state.status, SubmissionStatus.submitting);
    pending.complete(LoginSucceeded(tokenPair));
    await pumpEventQueue();
    expect(bloc.state.status, SubmissionStatus.success);
  });
}
