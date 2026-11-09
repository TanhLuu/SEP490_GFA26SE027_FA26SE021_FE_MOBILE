import 'package:bizconnect_mobile/app/theme/app_colors.dart';
import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'package:bizconnect_mobile/core/widgets/app_ui.dart';
import 'package:bizconnect_mobile/core/widgets/loading_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => AppColors.use(Brightness.light));
  for (final brightness in Brightness.values) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('Filter chips wrap and keep a 44px target at $brightness $scale', (tester) async {
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var removed = 0;
        const label =
            'Ngành nghề: Kết nối và phân phối sản phẩm công nghệ cho doanh nghiệp Việt Nam';
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.forBrightness(brightness),
            home: MediaQuery(
              data: MediaQueryData(
                size: const Size(320, 800),
                textScaler: TextScaler.linear(scale),
              ),
              child: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilterBar(
                    search: const TextField(),
                    tokens: [
                      (label: label, onRemove: () => removed++),
                      (label: 'Đang mở', onRemove: () => removed++),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (final token in [label, 'Đang mở']) {
          final target = find.ancestor(of: find.text(token), matching: find.byType(InkWell)).first;
          expect(tester.getSize(target).height, greaterThanOrEqualTo(44));
          expect(tester.getRect(target).right, lessThanOrEqualTo(304));
        }
        await tester.tap(find.text(label));
        expect(removed, 1);
        expect(tester.widget<Text>(find.text(label)).data, label);
      });

      testWidgets(
        'Loading button keeps label geometry and readable progress at $brightness $scale',
        (tester) async {
          tester.view.physicalSize = const Size(320, 800);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          late StateSetter update;
          var pending = false;
          var submitted = 0;
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.forBrightness(brightness),
              home: MediaQuery(
                data: MediaQueryData(
                  size: const Size(320, 800),
                  textScaler: TextScaler.linear(scale),
                ),
                child: Scaffold(
                  body: Padding(
                    padding: const EdgeInsets.all(16),
                    child: StatefulBuilder(
                      builder: (_, setState) {
                        update = setState;
                        return LoadingButton(
                          label: 'Lưu thông tin hồ sơ doanh nghiệp',
                          loading: pending,
                          onPressed: () => submitted++,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          );
          final originalSize = tester.getSize(find.byType(FilledButton));
          update(() => pending = true);
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(tester.getSize(find.byType(FilledButton)), originalSize);
          final spinner = tester.widget<CircularProgressIndicator>(
            find.byType(CircularProgressIndicator),
          );
          final theme = Theme.of(tester.element(find.byType(FilledButton)));
          expect(
            spinner.color,
            theme.filledButtonTheme.style!.foregroundColor!.resolve({WidgetState.disabled}),
          );
          await tester.tap(find.byType(FilledButton));
          expect(submitted, 0);
          update(() => pending = false);
          await tester.pumpAndSettle();
          expect(find.byType(CircularProgressIndicator), findsNothing);
          await tester.tap(find.byType(FilledButton));
          expect(submitted, 1);
        },
      );
    }
  }
}
