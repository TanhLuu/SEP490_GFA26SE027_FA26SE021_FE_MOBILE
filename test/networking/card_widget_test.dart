import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_repository.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_models.dart';
import 'package:bizconnect_mobile/features/networking/presentation/widgets/personal_business_card.dart';

class FakeNetworking implements NetworkingRepository {
  int calls = 0;
  AppFailure? failure;
  String qr = 'bizconnect:company:v1:00000000-0000-0000-0000-000000000001';
  @override
  Future<PersonalBusinessCardData> personalCard(String companyId) async {
    calls++;
    if (failure != null) throw failure!;
    return PersonalBusinessCardData(
      const CardPreview(
        companyId: 'company-a',
        companyDisplayName: 'Công ty An Bình',
        representativeName: 'Nguyễn An',
        email: 'contact@example.com',
        taxId: '0123456789',
        verified: true,
        industries: ['Công nghệ thông tin'],
      ),
      qr,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FakeNetworking repository;
  setUp(() {
    repository = FakeNetworking();
  });
  Future<void> mount(WidgetTester tester) => tester.pumpWidget(
    RepositoryProvider<NetworkingRepository>.value(
      value: repository,
      child: const MaterialApp(
        home: Scaffold(body: PersonalBusinessCard(companyId: 'company-a')),
      ),
    ),
  );
  testWidgets('MOB-B2B-001 [N] own card loads on demand and displays profile with fixed QR', (
    tester,
  ) async {
    await mount(tester);
    expect(repository.calls, 0);
    await tester.tap(find.text('Danh thiếp của tôi'));
    await tester.pumpAndSettle();
    expect(find.text('Công ty An Bình'), findsOneWidget);
    expect(find.text('Nguyễn An'), findsOneWidget);
    expect(find.text('contact@example.com'), findsOneWidget);
    expect(find.byKey(const ValueKey('business-card-qr')), findsOneWidget);
    expect(find.text('Mã danh thiếp'), findsNothing);
    expect(find.text('Đổi mã QR'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('MOB-B2B-002 [A] card load failure offers retry that loads fresh data', (
    tester,
  ) async {
    repository.failure = const AppFailure(FailureCategory.network);
    await mount(tester);
    await tester.tap(find.text('Danh thiếp của tôi'));
    await tester.pumpAndSettle();
    expect(find.text('Thử lại'), findsOneWidget);
    repository.failure = null;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(repository.calls, 2);
    expect(find.text('Công ty An Bình'), findsOneWidget);
  });
  testWidgets('MOB-B2B-003 [A] missing QR shows unavailable explanation', (tester) async {
    repository.qr = '';
    await mount(tester);
    await tester.tap(find.text('Danh thiếp của tôi'));
    await tester.pumpAndSettle();
    expect(find.text('Danh thiếp hiện không khả dụng để quét kết nối.'), findsOneWidget);
    expect(find.byKey(const ValueKey('business-card-qr')), findsNothing);
  });
}
