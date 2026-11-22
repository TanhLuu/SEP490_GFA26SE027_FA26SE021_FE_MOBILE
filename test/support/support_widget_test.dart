import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:bizconnect_mobile/features/support/data/support_repository.dart';
import 'package:bizconnect_mobile/features/support/presentation/pages/support_list_page.dart';
import 'package:bizconnect_mobile/features/support/presentation/pages/support_detail_page.dart';
import 'fakes.dart';

class FakeSupport implements SupportRepository {
  bool offline = false;
  List<SupportRecipient> targets = [const SupportRecipient('tenant-a', 'Hiệp hội A')];
  @override
  Future<SupportPage<SupportRequest>> list(String company, {int page = 1}) async =>
      const SupportPage([], 1, 20, 0);
  @override
  Future<List<SupportRecipient>> recipients(String company) async {
    if (offline) throw const AppFailure(FailureCategory.network);
    return targets;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class DetailSupport extends FakeSupport {
  String role = 'BUSINESS';
  SupportStatus status = SupportStatus.inProgress;
  @override
  Future<SupportRequest> detail(String company, String id) async => SupportRequest(
    id: id,
    subject: 'Hỗ trợ',
    status: status,
    statusCode: status.code,
    version: 1,
  );
  @override
  Future<SupportPage<SupportMessage>> messages(String company, String id, {int page = 1}) async =>
      SupportPage([SupportMessage(authorRole: role, body: 'Trao đổi')], page, 20, 1);
}

void main() {
  late FakeSupport repository;
  Future<void> mount(WidgetTester tester, {Widget page = const SupportListPage()}) async {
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
          child: MaterialApp(home: page),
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

  testWidgets('support hides composer while business waits for the support side', (tester) async {
    repository = DetailSupport();
    await mount(tester, page: const SupportDetailPage(requestId: 'request-a'));
    expect(find.textContaining('Đang chờ bên hỗ trợ phản hồi.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('resolved support is final even if the latest author is support', (tester) async {
    repository = DetailSupport()
      ..role = 'AA'
      ..status = SupportStatus.resolved;
    await mount(tester, page: const SupportDetailPage(requestId: 'request-a'));
    expect(find.textContaining('Yêu cầu đã được giải quyết và kết thúc.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('support composer appears when it is the business turn', (tester) async {
    repository = DetailSupport()..role = 'AA';
    await mount(tester, page: const SupportDetailPage(requestId: 'request-a'));
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byTooltip('Gửi phản hồi'), findsOneWidget);
  });
}
