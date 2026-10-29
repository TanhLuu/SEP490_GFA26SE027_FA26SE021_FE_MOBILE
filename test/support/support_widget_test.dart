import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/network/json_readers.dart';
import 'package:bizconnect_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:bizconnect_mobile/features/support/data/support_repository.dart';
import 'package:bizconnect_mobile/features/support/presentation/support_pages.dart';
import 'fakes.dart';

class FakeSupport implements SupportRepository {
  bool offline = false;
  List<Json> targets = [
    {'tenantId': 'tenant-a', 'displayName': 'Hiệp hội A'},
  ];
  @override
  Future<SupportPage> list(String company, {int page = 1}) async => const SupportPage([], 1, 20, 0);
  @override
  Future<List<Json>> recipients(String company) async {
    if (offline) throw const AppFailure(FailureCategory.network);
    return targets;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FakeSupport repository;
  Future<void> mount(WidgetTester tester) async {
    final session = FakeSession();
    final auth = AuthBloc(session: session);
    addTearDown(() async {
      await auth.close();
      await session.lost.close();
    });
    auth.add(const AuthSessionEstablished(businessSession));
    await auth.stream.firstWhere((state) => state.status == AuthStatus.authenticated);
    await tester.pumpWidget(
      RepositoryProvider<SupportRepository>.value(
        value: repository,
        child: BlocProvider.value(
          value: auth,
          child: const MaterialApp(home: SupportListPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    repository = FakeSupport();
  });
  testWidgets('MOB-SUPPORT-001 [N] empty inbox shows explanation and a create action', (
    tester,
  ) async {
    await mount(tester);
    expect(find.text('Chưa có yêu cầu hỗ trợ nào.'), findsOneWidget);
    expect(find.text('Gửi yêu cầu'), findsOneWidget);
  });
  testWidgets('MOB-SUPPORT-002 [N] create form offers BizConnect and related associations only', (
    tester,
  ) async {
    await mount(tester);
    await tester.tap(find.text('Gửi yêu cầu'));
    await tester.pumpAndSettle();
    expect(find.text('Gửi yêu cầu hỗ trợ'), findsOneWidget);
    expect(find.text('BizConnect'), findsWidgets);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    expect(find.text('Hiệp hội: Hiệp hội A'), findsWidgets);
    expect(find.text('Loại vấn đề'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('MOB-SUPPORT-003 [A] association lookup failure still permits BizConnect form', (
    tester,
  ) async {
    repository.offline = true;
    await mount(tester);
    expect(find.textContaining('Bạn vẫn có thể gửi BizConnect'), findsOneWidget);
    await tester.tap(find.text('Gửi yêu cầu'));
    await tester.pumpAndSettle();
    expect(find.text('Gửi yêu cầu hỗ trợ'), findsOneWidget);
    expect(find.text('BizConnect'), findsWidgets);
  });
}
