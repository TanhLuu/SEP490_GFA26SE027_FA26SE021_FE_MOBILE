import 'package:bizconnect_mobile/app/app.dart';
import 'package:bizconnect_mobile/app/theme/appearance.dart';
import 'package:bizconnect_mobile/features/auth/presentation/widgets/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  testWidgets(
    'starts at login and both auth forms follow the appearance choice without losing input',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final appearance = AppearanceController();
      await appearance.choose(ThemeMode.light);
      await tester.pumpWidget(
        BizConnectApp(
          authRepository: FakeAuthRepository(),
          accountRepository: FakeAccountRepository(),
          session: FakeSessionGateway(),
          communityRepository: FakeCommunityRepository(),
          appearance: appearance,
        ),
      );
      await tester.pumpAndSettle();

      Finder email() => find.widgetWithText(TextFormField, 'Email *');
      Brightness brightness() => Theme.of(tester.element(email())).brightness;
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Đăng nhập'), findsOneWidget);
      expect(find.text('Google'), findsNothing);
      expect(brightness(), Brightness.light);
      await tester.enterText(email(), 'owner@example.com');
      await appearance.choose(ThemeMode.dark);
      await tester.pumpAndSettle();
      expect(brightness(), Brightness.dark);
      expect(tester.widget<TextFormField>(email()).controller!.text, 'owner@example.com');

      final register = find.widgetWithText(TextButton, 'Đăng ký');
      await tester.ensureVisible(register);
      await tester.tap(register);
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('Họ và tên *'), findsOneWidget);
      expect(brightness(), Brightness.dark);
      await tester.enterText(email(), 'register@example.com');
      await appearance.choose(ThemeMode.light);
      await tester.pumpAndSettle();
      expect(brightness(), Brightness.light);
      expect(tester.widget<TextFormField>(email()).controller!.text, 'register@example.com');
      expect(tester.takeException(), isNull);
    },
  );
}
