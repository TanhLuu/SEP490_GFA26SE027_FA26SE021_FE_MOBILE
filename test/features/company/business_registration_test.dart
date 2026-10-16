import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bizconnect_mobile/app/router/app_router.dart';
import 'package:bizconnect_mobile/core/auth/access_context.dart';
import 'package:bizconnect_mobile/core/auth/auth_models.dart';
import 'package:bizconnect_mobile/core/auth/session_gateway.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:bizconnect_mobile/features/company/data/business_registration_repository.dart';
import 'package:bizconnect_mobile/features/company/data/company_repository.dart';
import 'package:bizconnect_mobile/features/company/presentation/pages/company_page.dart';
import 'package:bizconnect_mobile/features/company/presentation/bloc/business_registration_cubit.dart';
import 'package:bizconnect_mobile/features/company/presentation/pages/business_registration_pages.dart';
import 'package:bizconnect_mobile/features/membership/data/membership_repository.dart';
import 'package:bizconnect_mobile/features/membership/presentation/bloc/membership_cubits.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/fakes.dart';
import 'package:bizconnect_mobile/features/auth/domain/auth_repository.dart';
import 'package:bizconnect_mobile/features/auth/presentation/pages/verify_email_page.dart';

class Tokens implements AccessTokenSource {
  @override
  Future<String?> validAccessToken() async => 'test-only';
  @override
  Future<String?> refreshAccessToken() async => 'test-refreshed';
  @override
  Future<void> onAuthenticationLost() async {}
}

const base = BusinessRegistrationRepository.path;
Map<String, dynamic> view(String status, {int version = 4}) => {
  'registration': {
    'registrationId': 'reg',
    'status': status,
    'version': version,
    'decisionReason': 'Cần bổ sung giấy phép',
  },
  'company': {
    'companyId': 'company',
    'taxId': 'MST-no-auto-format',
    'legalName': 'Minh Phát',
    'displayName': 'Minh Phát',
    'version': 7,
  },
};
void main() {
  late FakeHttpAdapter adapter;
  late BusinessRegistrationRepository repository;
  late ApiClient api;
  setUp(() {
    adapter = FakeHttpAdapter({
      'GET $base/reg': (_) => (200, view('DRAFT')),
      'GET $base/reg/documents': (_) => (200, []),
      'GET $base/reg/history': (_) => (200, []),
    });
    api = ApiClient(baseUrl: 'https://gateway.test', dio: Dio()..httpClientAdapter = adapter)
      ..tokens = Tokens();
    repository = BusinessRegistrationRepository(api);
  });
  testWidgets('company keeps the representative name from the authenticated Business account', (
    tester,
  ) async {
    adapter.routes['GET /company-membership/api/companies/company'] = (_) => (
      200,
      {
        'company': {...view('APPROVED')['company'] as Map<String, dynamic>},
        'industries': [],
      },
    );
    final auth = AuthBloc(session: FakeSessionGateway())
      ..add(
        AuthSessionEstablished(
          SessionContext(
            account: AuthAccount.fromJson({
              'accountId': 'owner',
              'email': 'owner@example.test',
              'displayName': 'Nguyễn An',
            }),
            access: const ResolvedAccess(
              role: SystemRole.businessOwner,
              scopeType: 'COMPANY',
              scopeId: 'company',
            ),
          ),
        ),
      );
    addTearDown(auth.close);
    await tester.pump();
    await tester.pumpWidget(
      RepositoryProvider.value(
        value: CompanyRepository(api),
        child: BlocProvider.value(
          value: auth,
          child: const MaterialApp(home: CompanyPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tên người đại diện: Nguyễn An'), findsOneWidget);
    expect(find.text('Mã số thuế: MST-no-auto-format'), findsOneWidget);
    expect(find.text('Chức danh'), findsNothing);
    expect(find.text('Số điện thoại doanh nghiệp: Không có'), findsOneWidget);
    expect(find.text('Email doanh nghiệp: Không có'), findsOneWidget);
    expect(find.text('Địa chỉ doanh nghiệp: Không có'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('public preview reads the public endpoint without a bearer or private owner fields', (
    tester,
  ) async {
    const route = '/company-membership/api/companies/company/public-profile';
    adapter.routes['GET $route'] = (_) => (
      200,
      {
        'company': {'displayName': 'Minh Phát'},
        'industries': [],
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        home: PublicCompanyPreview(repository: CompanyRepository(api), companyId: 'company'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Minh Phát'), findsOneWidget);
    expect(adapter.callsTo('GET $route').single.authorization, isNull);
    expect(adapter.callsTo('GET /company-membership/api/companies/company'), isEmpty);
  });
  testWidgets(
    'authenticated email verification refreshes the IAM profile before onboarding continues',
    (tester) async {
      final account = AuthAccount.fromJson({
        'accountId': 'account',
        'email': 'account@example.test',
        'onboardingRole': 'BUSINESS_OWNER',
      });
      final verified = AuthAccount.fromJson({
        'accountId': 'account',
        'email': 'account@example.test',
        'onboardingRole': 'BUSINESS_OWNER',
        'emailVerifiedAt': '2026-10-14T00:00:00Z',
      });
      final session = FakeSessionGateway()
        ..restored = SessionContext(account: verified, access: const UnresolvedAccess());
      final auth = AuthBloc(session: session)
        ..add(
          AuthSessionEstablished(
            SessionContext(account: account, access: const UnresolvedAccess()),
          ),
        );
      await tester.pump();
      addTearDown(auth.close);
      await tester.pumpWidget(
        RepositoryProvider<AuthRepository>.value(
          value: VerifyRepository(),
          child: BlocProvider.value(
            value: auth,
            child: const MaterialApp(home: VerifyEmailPage(email: 'account@example.test')),
          ),
        ),
      );
      await tester.enterText(find.widgetWithText(TextFormField, 'Mã xác thực *'), 'A' * 43);
      await tester.ensureVisible(find.text('Xác thực email').last);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Xác thực email'));
      await tester.pumpAndSettle();
      expect(find.text('Email đã được xác thực'), findsOneWidget);
      await tester.tap(find.text('Tiếp tục'));
      await tester.pumpAndSettle();
      expect(auth.state.account?.emailVerifiedAt, isNotNull);
      expect(auth.state.access, isA<UnresolvedAccess>());
    },
  );
  test('mine is self-only and preserves server pagination and decision reason', () async {
    adapter.routes['GET $base/mine'] = (_) => (
      200,
      {
        'items': [
          {'registrationId': 'reg', 'decisionReason': 'Thiếu giấy phép'},
        ],
        'page': 1,
        'total': 21,
      },
    );
    final cubit = RegistrationListCubit(repository);
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.items.single['decisionReason'], 'Thiếu giấy phép');
    expect(cubit.state.total, 21);
    expect(adapter.callsTo('GET $base/mine').single.authorization, 'Bearer test-only');
    expect(
      adapter.requests.every((request) => request.path.contains('accountId') == false),
      isTrue,
    );
  });
  test('create sends profile only and uses backend ID without granting owner access', () async {
    final fields = {'taxId': 'MST-no-auto-format', 'legalName': 'Legal', 'displayName': 'Display'};
    adapter.routes['POST $base'] = (request) {
      expect(request.body, fields);
      return (201, view('DRAFT'));
    };
    final cubit = BusinessRegistrationCubit(repository, null);
    addTearDown(cubit.close);
    expect(await cubit.create(fields), 'reg');
    expect(adapter.requests.any((request) => request.path.contains('/iam/')), isFalse);
  });
  test('uncertain create cannot be repeated automatically', () async {
    adapter.routes['POST $base'] = (_) => (503, {'code': 'UNAVAILABLE'});
    final cubit = BusinessRegistrationCubit(repository, null);
    addTearDown(cubit.close);
    expect(await cubit.create({}), isNull);
    expect(await cubit.create({}), isNull);
    expect(adapter.callsTo('POST $base'), hasLength(1));
    expect(cubit.state.reloadRequired, isTrue);
  });
  test('save includes independent registration and company concurrency versions', () async {
    final cubit = BusinessRegistrationCubit(repository, 'reg');
    addTearDown(cubit.close);
    await cubit.load();
    adapter.routes['PUT $base/reg'] = (request) {
      expect(request.body, {
        'taxId': 'MST',
        'legalName': 'Legal',
        'displayName': 'Display',
        'version': 4,
        'companyVersion': 7,
      });
      return (200, view('DRAFT', version: 5));
    };
    expect(
      await cubit.save({'taxId': 'MST', 'legalName': 'Legal', 'displayName': 'Display'}),
      isTrue,
    );
  });
  for (final status in ['DRAFT', 'NEED_MORE_INFO', 'REJECTED']) {
    test('$status uses correct submit action and reloads status/history', () async {
      adapter.routes['GET $base/reg'] = (_) => (200, view(status));
      final cubit = BusinessRegistrationCubit(repository, 'reg');
      addTearDown(cubit.close);
      await cubit.load();
      final action = status == 'DRAFT' ? 'submit' : 'resubmit';
      adapter.routes['POST $base/reg/$action'] = (request) {
        expect(request.body, {'version': 4});
        adapter.routes['GET $base/reg'] = (_) => (200, view('SUBMITTED', version: 5));
        adapter.routes['GET $base/reg/history'] = (_) => (
          200,
          [
            {'toStatus': 'SUBMITTED'},
          ],
        );
        return (200, view('SUBMITTED', version: 5));
      };
      expect(await cubit.submit(), isTrue);
      expect(cubit.state.registration['status'], 'SUBMITTED');
      expect(cubit.state.history, hasLength(1));
    });
  }
  test(
    'rejected resubmission preserves reason and allows correction after validation failure',
    () async {
      adapter.routes['GET $base/reg'] = (_) => (200, view('REJECTED'));
      adapter.routes['POST $base/reg/resubmit'] = (_) =>
          (400, {'code': 'REGISTRATION_SUPPLEMENT_REQUIRED'});
      final cubit = BusinessRegistrationCubit(repository, 'reg');
      addTearDown(cubit.close);
      await cubit.load();
      expect(await cubit.submit(), isFalse);
      expect(cubit.state.registration['decisionReason'], 'Cần bổ sung giấy phép');
      expect(cubit.state.editable && cubit.state.writable, isTrue);
    },
  );
  test('approved/submitted records cannot save or submit from mobile', () async {
    for (final status in ['APPROVED', 'SUBMITTED', 'UNDER_REVIEW']) {
      adapter.routes['GET $base/reg'] = (_) => (200, view(status));
      final cubit = BusinessRegistrationCubit(repository, 'reg');
      await cubit.load();
      expect(await cubit.save({}), isFalse);
      expect(await cubit.submit(), isFalse);
      await cubit.close();
    }
    expect(adapter.requests.where((request) => request.method != 'GET'), isEmpty);
  });
  test('upload uses actual multipart endpoint, file MIME and optimistic concurrency', () async {
    adapter.routes['POST $base/reg/documents/upload'] = (request) {
      final form = request.body as FormData;
      expect(Map.fromEntries(form.fields), {
        'version': '4',
        'documentType': 'BUSINESS_REGISTRATION_CERTIFICATE',
      });
      expect(form.files.single.value.filename, 'permit.pdf');
      expect(form.files.single.value.contentType.toString(), 'application/pdf');
      return (201, {'documentId': 'doc'});
    };
    await repository.upload(
      'reg',
      4,
      'BUSINESS_REGISTRATION_CERTIFICATE',
      'permit.pdf',
      Uint8List.fromList([1, 2, 3]),
    );
    expect(adapter.callsTo('POST $base/reg/documents/upload'), hasLength(1));
  });
  test('invalid type or oversized file is rejected before an HTTP call', () async {
    for (final file in [
      ('permit.exe', 1),
      ('permit.pdf', RegistrationDocumentPolicy.maxBytes + 1),
      ('permit.png', 0),
    ]) {
      await expectLater(
        repository.upload('reg', 4, 'EVIDENCE', file.$1, Uint8List(file.$2)),
        throwsA(isA<AppFailure>()),
      );
    }
    expect(adapter.requests, isEmpty);
  });
  test('IAM onboarding marker opens applicant pages but never operational membership pages', () {
    AuthState state(String role, {AccessContext access = const UnresolvedAccess()}) =>
        AuthState.authenticated(
          SessionContext(
            account: AuthAccount.fromJson({
              'accountId': 'account',
              'email': 'account@example.test',
              'onboardingRole': role,
            }),
            access: access,
          ),
        );
    final owner = state('BUSINESS_OWNER');
    expect(resolveRedirect(owner, '/home'), '/business-registration');
    expect(resolveRedirect(owner, '/business-registration/reg'), isNull);
    expect(resolveRedirect(owner, '/verify-email'), isNull);
    expect(resolveRedirect(owner, '/memberships'), '/business-registration');
    for (final role in ['ASSOCIATION_ADMIN', 'UNKNOWN']) {
      expect(resolveRedirect(state(role), '/business-registration'), isNotNull);
    }
    expect(
      resolveRedirect(
        state(
          'BUSINESS_OWNER',
          access: const ResolvedAccess(role: SystemRole.superAdmin, scopeType: 'PLATFORM'),
        ),
        '/business-registration',
      ),
      '/web-only',
    );
  });
  test(
    'own join applications are listed from the company-scoped API with association names',
    () async {
      const path = '/company-membership/api/companies/company/membership-applications';
      adapter.routes['GET $path'] = (_) => (
        200,
        {
          'items': [
            {'applicationId': 'application', 'tenantId': 'tenant', 'status': 'SUBMITTED'},
          ],
          'page': 1,
          'total': 1,
        },
      );
      final cubit = MembershipListCubit(MembershipRepository(api), 'company', applications: true);
      addTearDown(cubit.close);
      await cubit.load();
      expect(adapter.callsTo('GET $path'), hasLength(1));
      expect(cubit.state.rows.single['applicationId'], 'application');
      expect(cubit.state.rows.single['tenantName'], isNotEmpty);
    },
  );
  test('existing invitation list and decline call company-scoped APIs', () async {
    const path = '/company-membership/api/companies/company/membership-invitations';
    adapter.routes['GET $path'] = (_) => (
      200,
      {
        'items': [
          {
            'invitation': {'invitationId': 'invite', 'status': 'PENDING'},
            'effectiveStatus': 'PENDING',
          },
        ],
        'page': 1,
        'total': 1,
      },
    );
    adapter.routes['POST $path/invite/decline'] = (_) => (
      200,
      {
        'invitation': {'invitationId': 'invite', 'status': 'DECLINED'},
        'effectiveStatus': 'DECLINED',
      },
    );
    final cubit = MembershipListCubit(MembershipRepository(api), 'company', invitations: true);
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.rows, hasLength(1));
    await cubit.respond('invite', false);
    expect(adapter.callsTo('POST $path/invite/decline'), hasLength(1));
    expect(cubit.state.acceptedApplicationId, isNull);
  });
  for (final status in ['NEED_MORE_INFO', 'REJECTED', 'APPROVED']) {
    testWidgets('detail shows $status decision and exposes only permitted actions', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      adapter.routes['GET $base/reg'] = (_) => (200, view(status));
      await tester.pumpWidget(
        RepositoryProvider.value(
          value: repository,
          child: const MaterialApp(home: BusinessRegistrationPage(id: 'reg')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Cần bổ sung giấy phép'), findsOneWidget);
      if (status == 'APPROVED') {
        expect(find.text('Nộp lại hồ sơ'), findsNothing);
        expect(find.text('Tải giấy tờ lên'), findsNothing);
        expect(find.text('Kiểm tra quyền doanh nghiệp'), findsOneWidget);
      } else {
        await tester.scrollUntilVisible(
          find.text('Nộp lại hồ sơ'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Nộp lại hồ sơ'), findsOneWidget);
        expect(find.text('Tải giấy tờ lên'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('form requires tax ID, accepts arbitrary format, retains corrections after failure', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: BusinessRegistrationForm(
              busy: false,
              onSave: (fields) async {
                calls++;
                expect(fields['taxId'], 'MST-any-format');
                return false;
              },
            ),
          ),
        ),
      ),
    );
    Finder field(String label) => find.widgetWithText(TextFormField, label);
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lưu hồ sơ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu hồ sơ'));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(find.text('Vui lòng nhập mã số thuế.'), findsOneWidget);
    await tester.enterText(field('Mã số thuế'), 'MST-any-format');
    await tester.enterText(field('Tên pháp lý'), 'Legal');
    await tester.enterText(field('Tên hiển thị'), 'Display');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lưu hồ sơ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu hồ sơ'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(tester.widget<TextFormField>(field('Mã số thuế')).controller!.text, 'MST-any-format');
    expect(tester.widget<TextFormField>(field('Tên hiển thị')).controller!.text, 'Display');
  });
}

class VerifyRepository extends FakeAuthRepository {
  @override
  Future<void> verifyEmail(String token) async {}
}
