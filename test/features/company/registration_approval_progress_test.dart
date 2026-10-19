import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:bizconnect_mobile/core/auth/access_context.dart';
import 'package:bizconnect_mobile/core/auth/session_gateway.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:bizconnect_mobile/features/company/data/company_repository.dart';
import 'package:bizconnect_mobile/features/company/presentation/registration_approval_progress.dart';
import 'package:bizconnect_mobile/features/membership/presentation/membership_routes.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/fakes.dart';
import 'business_registration_test.dart' show Tokens;

const access = ResolvedAccess(
  role: SystemRole.businessOwner,
  scopeType: 'COMPANY',
  scopeId: 'company',
);
const iam = '/iam/api/accounts/me/company-access';
Object owner({String company = 'company', String role = 'BUSINESS_OWNER'}) => {
  'scopeType': 'COMPANY',
  'scopeId': company,
  'roles': [
    {'code': role, 'type': 'SYSTEM'},
  ],
  'permissions': [],
};

class SlowOwner extends CompanyRepository {
  SlowOwner(super.api);
  final answer = Completer<ResolvedAccess?>();
  @override
  Future<ResolvedAccess?> discoverOwner() => answer.future;
}

void main() {
  late AuthBloc auth;
  late FakeHttpAdapter adapter;
  late CompanyRepository repository;
  late GoRouter router;
  late ValueNotifier<String> status;
  var reads = 0;
  setUp(() {
    reads = 0;
    status = ValueNotifier('APPROVED');
    adapter = FakeHttpAdapter({'GET $iam': (_) => (204, null)});
    repository = CompanyRepository(
      ApiClient(baseUrl: 'https://gateway.test', dio: Dio()..httpClientAdapter = adapter)
        ..tokens = Tokens(),
    );
  });
  Future<void> mount(WidgetTester tester) async {
    auth = AuthBloc(session: FakeSessionGateway());
    auth.add(
      const AuthSessionEstablished(
        SessionContext(account: testAccount, access: UnresolvedAccess()),
      ),
    );
    await tester.pump();
    router = GoRouter(
      initialLocation: '/registration',
      routes: [
        GoRoute(
          path: '/registration',
          builder: (_, _) => Scaffold(
            body: ValueListenableBuilder(
              valueListenable: status,
              builder: (_, value, _) => RegistrationApprovalProgress(
                status: value,
                companyId: 'company',
                repository: repository,
                reload: () async {
                  reads++;
                  status.value = 'APPROVED';
                },
              ),
            ),
          ),
        ),
        GoRoute(
          path: intakePath,
          builder: (_, _) => const Scaffold(body: Text('Danh sách hiệp hội')),
        ),
      ],
    );
    addTearDown(() async {
      router.dispose();
      status.dispose();
      await auth.close();
    });
    await tester.pumpWidget(
      BlocProvider.value(
        value: auth,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
  }

  Future<void> dispose(WidgetTester tester) => tester.pumpWidget(const SizedBox.shrink());

  testWidgets(
    'pending approval and delayed IAM provisioning move to associations without any tap',
    (tester) async {
      status.value = 'SUBMITTED';
      await mount(tester);
      await tester.pumpAndSettle();
      expect(adapter.callsTo('GET $iam'), isEmpty);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(reads, 1);
      expect(find.textContaining('Hồ sơ đã duyệt'), findsOneWidget);
      expect(find.text('Danh sách hiệp hội'), findsNothing);
      adapter.routes['GET $iam'] = (_) => (200, owner());
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.text('Danh sách hiệp hội'), findsOneWidget);
      expect((auth.state.access as ResolvedAccess).scopeId, 'company');
      await dispose(tester);
    },
  );
  for (final body in [owner(company: 'another-company'), owner(role: 'ASSOCIATION_ADMIN'), null]) {
    testWidgets('never enters the directory for absent or unrelated Company authority: $body', (
      tester,
    ) async {
      adapter.routes['GET $iam'] = (_) => (body == null ? 204 : 200, body);
      await mount(tester);
      await tester.pumpAndSettle();
      expect(find.text('Danh sách hiệp hội'), findsNothing);
      expect(auth.state.access, isA<UnresolvedAccess>());
      await dispose(tester);
    });
  }
  testWidgets('pauses checks in background and resumes automatically; disposal stops polling', (
    tester,
  ) async {
    await mount(tester);
    await tester.pumpAndSettle();
    final count = adapter.callsTo('GET $iam').length;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 10));
    expect(adapter.callsTo('GET $iam'), hasLength(count));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(adapter.callsTo('GET $iam'), hasLength(count + 1));
    await dispose(tester);
    await tester.pump(const Duration(seconds: 10));
    expect(adapter.callsTo('GET $iam'), hasLength(count + 1));
  });
  testWidgets('a late IAM answer cannot restore a signed-out session', (tester) async {
    final slow = SlowOwner(repository.api);
    repository = slow;
    await mount(tester);
    await tester.pumpAndSettle();
    auth.add(const AuthSessionExpired());
    await tester.pumpAndSettle();
    slow.answer.complete(access);
    await tester.pumpAndSettle();
    expect(auth.state.status, AuthStatus.unauthenticated);
    expect(find.text('Danh sách hiệp hội'), findsNothing);
    await dispose(tester);
  });
}
