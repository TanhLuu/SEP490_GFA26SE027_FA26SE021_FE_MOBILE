import 'package:bizconnect_mobile/features/networking/domain/networking_models.dart';
import 'package:bizconnect_mobile/features/networking/presentation/networking_paths.dart';
import 'package:bizconnect_mobile/features/networking/presentation/widgets/existing_connection_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 14);
  BusinessNeed post(int days, {String status = 'ACTIVE'}) => BusinessNeed(
    businessNeedId: 'p',
    companyId: 'c',
    title: 'Cà phê',
    description: '',
    needType: 'SELL',
    status: status,
    expiresAt: now.add(Duration(days: days)),
  );

  test('Gia hạn mặc định chỉ khi còn dưới 30 ngày và bài chưa đóng', () {
    expect(post(29).canExtendAt(now, 30), isTrue);
    expect(post(1, status: 'PAUSED').canExtendAt(now, 30), isTrue);
    for (final days in [-1, 0, 30, 60]) {
      expect(post(days).canExtendAt(now, 30), isFalse);
    }
    expect(post(5, status: 'CLOSED').canExtendAt(now, 30), isFalse);
  });
  test('Nguồn kết nối mang đúng hiệp hội sang trang bài viết và hồ sơ', () {
    final source = ConnectionContext.fromJson({
      'tenantId': 'hoa-binh',
      'sourceType': 'BUSINESS_NEED',
      'sourceRefId': 'p',
    });
    expect(
      networkingNeedPath(source.sourceRefId!, tenantId: source.tenantId),
      '/networking/needs/p?tenantId=hoa-binh',
    );
    expect(
      networkingCompanyPath('b', tenantId: source.tenantId),
      '/networking/companies/b?tenantId=hoa-binh',
    );
    expect(networkingNeedPath('p'), '/networking/needs/p');
  });
  test('Thời gian chờ chỉ áp dụng cho kết nối đã kết thúc', () {
    final row = {
      'connectionId': 'a',
      'version': 3,
      'retryAt': DateTime.now().toUtc().add(const Duration(hours: 2)).toIso8601String(),
    };
    expect(CompanyConnection.fromJson({...row, 'status': 'DECLINED'}).coolingDown, isTrue);
    expect(CompanyConnection.fromJson({...row, 'status': 'CONNECTED'}).coolingDown, isFalse);
  });
  testWidgets('Thao tác thay đổi theo quan hệ hiện tại', (tester) async {
    String? action;
    Future<void> show(String status, {bool incoming = false}) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExistingConnectionButton(
            connection: CompanyConnection(connectionId: 'c', status: status, isIncoming: incoming),
            respond: (v) => action = v,
            reload: () {},
          ),
        ),
      ),
    );
    await show('CONNECTED');
    expect(find.text('Nhắn tin'), findsOneWidget);
    expect(find.text('Đặt lịch hẹn'), findsOneWidget);
    await show('PENDING', incoming: true);
    await tester.tap(find.text('Đồng ý'));
    expect(action, 'accept');
    await tester.tap(find.text('Từ chối'));
    await tester.pumpAndSettle();
    expect(action, 'accept');
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(action, 'accept');
    await tester.tap(find.text('Từ chối'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Từ chối').last);
    await tester.pumpAndSettle();
    expect(action, 'decline');
    await show('PENDING');
    await tester.tap(find.text('Thu hồi lời mời'));
    await tester.pumpAndSettle();
    expect(action, 'decline');
    expect(find.textContaining('15 phút'), findsOneWidget);
    await tester.tap(find.text('Thu hồi'));
    await tester.pumpAndSettle();
    expect(action, 'withdraw');
    await show('BLOCKED');
    await tester.tap(find.text('Bỏ chặn'));
    expect(action, 'unblock');
    await show('UNAVAILABLE');
    expect(find.byType(OutlinedButton), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
  });
}
