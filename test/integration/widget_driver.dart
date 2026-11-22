import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'test_app.dart';

Future<void> pumpUntil(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 100; i++) {
    await tester.pump(const Duration(milliseconds: 20));
    if (done()) return;
  }
  fail('Frontend did not finish the expected HTTP/state transition');
}

Future<void> mountLogin(WidgetTester tester, TestApp app) async {
  await tester.pumpWidget(app.widget());
  app.auth.add(const AuthStarted());
  await pumpUntil(
    tester,
    () => find.widgetWithText(FilledButton, 'Đăng nhập').evaluate().isNotEmpty,
  );
}

Future<void> signIn(WidgetTester tester) async {
  await tester.enterText(find.byType(TextFormField).at(0), 'Owner@Example.com');
  await tester.enterText(find.byType(TextFormField).at(1), 'integration-password');
  final button = find.widgetWithText(FilledButton, 'Đăng nhập');
  await tester.ensureVisible(button);
  await tester.tap(button);
}
