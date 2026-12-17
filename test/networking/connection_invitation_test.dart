import 'package:bizconnect_mobile/features/networking/domain/networking_models.dart';
import 'package:bizconnect_mobile/features/networking/presentation/widgets/connection_invitation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Chặn gửi trùng, chặn liên hệ và tôn trọng hạn chờ do máy chủ cấp', () {
    CompanyConnection state(String status, {DateTime? retry}) =>
        CompanyConnection(connectionId: 'id', status: status, isIncoming: false, retryAt: retry);
    expect(invitationWarning(null), isNull);
    for (final status in ['CLOSED', 'DECLINED', 'CANCELLED']) {
      expect(invitationWarning(state(status)), isNull);
      expect(
        invitationWarning(state(status, retry: DateTime.now().add(const Duration(minutes: 15)))),
        isNotNull,
      );
    }
    for (final status in ['PENDING', 'CONNECTED', 'BLOCKED', 'UNAVAILABLE']) {
      expect(invitationWarning(state(status)), isNotNull);
    }
  });

  testWidgets('Chọn hiệp hội và xác nhận trước khi dùng lượt', (tester) async {
    Invitation? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showDialog<Invitation>(
                  context: context,
                  builder: (_) => const InvitationDialog(
                    name: 'Hưng Thịnh',
                    choices: {'a': 'Hòa Bình', 'b': 'Hà Nội'},
                    preferred: 'a',
                  ),
                );
              },
              child: const Text('Kết nối'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Kết nối'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 lượt kết nối'), findsOneWidget);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(result, isNull);
    await tester.tap(find.text('Kết nối'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hòa Bình').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hà Nội').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '  Chào bạn  ');
    await tester.tap(find.text('Gửi lời mời'));
    await tester.pumpAndSettle();
    expect(result, (tenantId: 'b', reason: 'Chào bạn'));
  });
}
