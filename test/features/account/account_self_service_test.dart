import 'package:bizconnect_mobile/app/app.dart';
import 'package:bizconnect_mobile/core/auth/access_context.dart';
import 'package:bizconnect_mobile/core/auth/auth_models.dart';
import 'package:bizconnect_mobile/core/auth/session_gateway.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
