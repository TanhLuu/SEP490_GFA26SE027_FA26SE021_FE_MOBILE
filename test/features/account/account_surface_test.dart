import 'package:bizconnect_mobile/app/theme/app_colors.dart';
import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'package:bizconnect_mobile/core/auth/auth_models.dart';
import 'package:bizconnect_mobile/features/account/presentation/widgets/account_summary_card.dart';
import 'package:bizconnect_mobile/features/account/presentation/widgets/settings_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('account surfaces fit a narrow screen with large text in ${brightness.name}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      addTearDown(() => AppColors.use(Brightness.light));

      for (final status in AccountStatus.values) {
        var opened = false;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.forBrightness(brightness),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  AccountSummaryCard(
                    account: AuthAccount(
                      id: 'account',
                      email: 'long.email.address.for.layout@example.com',
                      displayName: 'Nguyễn Hoàng Minh Anh',
                      phone: null,
                      status: status,
                      emailVerifiedAt: null,
                      createdAt: null,
                    ),
                  ),
                  const SettingsSectionLabel('Tài khoản'),
                  SettingsGroup(
                    children: [
                      SettingsTile(
                        icon: Icons.person_outline,
                        title: 'Hồ sơ cá nhân',
                        subtitle: 'Họ và tên, số điện thoại',
                        onTap: () => opened = true,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text(accountStatusLabels[status]!), findsOneWidget);
        await tester.ensureVisible(find.text('Hồ sơ cá nhân'));
        await tester.tap(find.text('Hồ sơ cá nhân'));
        expect(opened, isTrue);
        expect(tester.takeException(), isNull);
      }
    });
  }
}
