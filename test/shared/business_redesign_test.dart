import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'package:bizconnect_mobile/core/widgets/record_form.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_models.dart';
import 'package:bizconnect_mobile/features/networking/presentation/pages/discovery_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  void viewport(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget app(Widget child, {Brightness brightness = Brightness.light}) => MaterialApp(
    theme: AppTheme.forBrightness(brightness),
    builder: (_, child) => MediaQuery(
      data: MediaQueryData.fromView(
        WidgetsBinding.instance.platformDispatcher.views.first,
      ).copyWith(textScaler: const TextScaler.linear(2)),
      child: child!,
    ),
    home: child,
  );

  for (final size in [const Size(320, 640), const Size(600, 960)]) {
    for (final brightness in Brightness.values) {
      testWidgets('Business post opens once with long content at 2x $size $brightness', (
        tester,
      ) async {
        viewport(tester, size);
        var opened = 0;
        const need = BusinessNeed(
          businessNeedId: 'need-1',
          companyId: 'company-1',
          needType: 'SELL',
          status: 'ACTIVE',
          title: 'Hợp tác phân phối sản phẩm công nghệ cho doanh nghiệp Việt Nam',
          description:
              'Tìm đối tác phân phối với kinh nghiệm triển khai và hỗ trợ khách hàng doanh nghiệp.',
        );
        await tester.pumpWidget(
          app(
            Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [NeedCard(need: need, onTap: () => opened++)],
              ),
            ),
            brightness: brightness,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text(need.title), findsOneWidget);
        expect(find.text(need.description), findsOneWidget);
        await tester.tap(find.text(need.title));
        await tester.pumpAndSettle();
        expect(opened, 1);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('Business sheet keeps validation and returns only editable fields with keyboard', (
    tester,
  ) async {
    viewport(tester, const Size(320, 640));
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    addTearDown(tester.view.resetViewInsets);
    Map<String, dynamic>? result;
    await tester.pumpWidget(
      app(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showRecordForm(
                  context,
                  title: 'Thông tin doanh nghiệp',
                  fields: const [RecordField('name', 'Tên doanh nghiệp', required: true)],
                  initial: const {'serverManagedId': 'unchanged'},
                );
              },
              child: const Text('Mở biểu mẫu'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mở biểu mẫu'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lưu thông tin'));
    await tester.tap(find.text('Lưu thông tin'));
    await tester.pumpAndSettle();
    expect(find.text('Vui lòng nhập tên doanh nghiệp.'), findsOneWidget);
    expect(result, isNull);
    await tester.ensureVisible(find.byType(TextFormField));
    await tester.enterText(find.byType(TextFormField), '  Công ty ABC  ');
    await tester.ensureVisible(find.text('Lưu thông tin'));
    await tester.tap(find.text('Lưu thông tin'));
    await tester.pumpAndSettle();
    expect(result, {'name': 'Công ty ABC'});
    expect(tester.takeException(), isNull);
  });

  testWidgets('Closing business sheet discards unsaved input', (tester) async {
    viewport(tester, const Size(320, 640));
    Map<String, dynamic>? result;
    var closed = false;
    await tester.pumpWidget(
      app(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showRecordForm(
                  context,
                  title: 'Cập nhật hồ sơ',
                  fields: const [RecordField('name', 'Tên')],
                );
                closed = true;
              },
              child: const Text('Mở biểu mẫu'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mở biểu mẫu'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Chưa lưu');
    await tester.ensureVisible(find.text('Đóng'));
    await tester.tap(find.text('Đóng'));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect(result, isNull);
    expect(tester.takeException(), isNull);
  });
}
