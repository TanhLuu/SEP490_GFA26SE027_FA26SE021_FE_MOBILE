import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'package:bizconnect_mobile/features/account/domain/account_models.dart';
import 'package:bizconnect_mobile/features/account/domain/account_repository.dart';
import 'package:bizconnect_mobile/features/account/presentation/pages/sessions_page.dart';
import 'package:bizconnect_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

class _RecordingSession extends FakeSession {
  final calls = <bool>[];
  @override
  Future<void> logout({bool allDevices = false}) async => calls.add(allDevices);
}

class _Accounts implements AccountRepository {
  @override
  Future<List<AccountSession>> sessions() async => [
    AccountSession(
      id: 'session-a',
      deviceName: 'Pixel 8',
      platform: 'ANDROID',
      browser: null,
      ipAddress: null,
      createdAt: DateTime.utc(2026, 11, 23),
      lastSeenAt: DateTime.utc(2026, 11, 23),
      idleExpiresAt: DateTime.utc(2099),
      absoluteExpiresAt: DateTime.utc(2099),
      mfaVerified: false,
      revokedAt: null,
      isCurrent: true,
    ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Future<(_RecordingSession, AuthBloc)> pumpSessions(WidgetTester tester) async {
    final session = _RecordingSession();
    final auth = AuthBloc(session: session);
    addTearDown(() => auth.close().ignore());
    addTearDown(session.lost.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.forBrightness(Brightness.light),
        home: RepositoryProvider<AccountRepository>.value(
          value: _Accounts(),
          child: BlocProvider.value(value: auth, child: const SessionsPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (session, auth);
  }

  testWidgets('TC-F006-05 sessions screen signs out of every device after confirmation', (
    tester,
  ) async {
    final (session, _) = await pumpSessions(tester);

    await tester.scrollUntilVisible(find.text('Đăng xuất khỏi mọi thiết bị'), 100);
    await tester.tap(find.text('Đăng xuất khỏi mọi thiết bị'));
    await tester.pumpAndSettle();
    expect(find.text('Đăng xuất khỏi mọi thiết bị?'), findsOneWidget);

    await tester.tap(find.text('Đăng xuất tất cả'));
    await tester.pumpAndSettle();
    expect(session.calls, [true]);
  });

  testWidgets('TC-F006-05 cancelling the confirmation keeps every session', (tester) async {
    final (session, _) = await pumpSessions(tester);

    await tester.scrollUntilVisible(find.text('Đăng xuất khỏi mọi thiết bị'), 100);
    await tester.tap(find.text('Đăng xuất khỏi mọi thiết bị'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(session.calls, isEmpty);
  });
}
