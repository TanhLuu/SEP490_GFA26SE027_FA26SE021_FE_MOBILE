import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/widgets/loading_button.dart';
import 'package:bizconnect_mobile/core/widgets/confirm_sheet.dart';

void main() {
  testWidgets('MOB-UI-001 [A] loading button shows progress and ignores further taps', (
    tester,
  ) async {
    int calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LoadingButton(
            label: 'Đang gửi',
            loading: true,
            onPressed: () {
              calls++;
            },
          ),
        ),
      ),
    );
    await tester.tap(find.byType(FilledButton));
    expect(calls, 0);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
  testWidgets('MOB-UI-002 [N] dismissing delete conversation confirmation returns false', (
    tester,
  ) async {
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showConfirmSheet(
                  context,
                  title: 'Xóa cuộc trò chuyện',
                  message: 'Chỉ xóa lịch sử phía bạn.',
                  confirmLabel: 'Xóa',
                );
              },
              child: const Text('Mở'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mở'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });
}
