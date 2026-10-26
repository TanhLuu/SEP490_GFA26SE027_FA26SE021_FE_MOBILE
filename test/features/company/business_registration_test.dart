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
import 'package:bizconnect_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:bizconnect_mobile/features/company/data/business_registration_repository.dart';
import 'package:bizconnect_mobile/features/company/presentation/bloc/business_registration_cubit.dart';
import 'package:bizconnect_mobile/features/company/presentation/pages/business_registration_pages.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/fakes.dart';

class Tokens implements AccessTokenSource {
  @override
  Future<String?> validAccessToken() async => 'test-only';
  @override
  Future<String?> refreshAccessToken() async => 'test-refreshed';
  @override
  Future<void> onAuthenticationLost() async {}
}

const base = BusinessRegistrationRepository.path;
Map<String, dynamic> view(String status, {int version = 4, bool complete = false}) => {
  'documentChecklist': {
    'types': [
      {
        'code': 'BUSINESS_REGISTRATION_CERTIFICATE',
        'name': 'Giấy chứng nhận đăng ký doanh nghiệp',
        'isRequired': true,
      },
      {'code': 'DOC_OPTIONAL', 'name': 'Giấy phép bổ sung', 'isRequired': false},
    ],
    'missingTypes': complete
        ? []
        : [
            {
              'code': 'BUSINESS_REGISTRATION_CERTIFICATE',
              'name': 'Giấy chứng nhận đăng ký doanh nghiệp',
            },
          ],
    'isComplete': complete,
  },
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
  late AuthBloc onboardingAuth;
  setUp(() async {
    adapter = FakeHttpAdapter({
      'GET $base/reg': (_) => (200, view('DRAFT')),
      'GET $base/reg/documents': (_) => (200, []),
      'GET $base/reg/history': (_) => (200, []),
      'GET /iam/api/accounts/me/company-access': (_) => (204, null),
    });
    api = ApiClient(baseUrl: 'https://gateway.test', dio: Dio()..httpClientAdapter = adapter)
      ..tokens = Tokens();
    repository = BusinessRegistrationRepository(api);
    onboardingAuth = AuthBloc(session: FakeSessionGateway());
    final ready = onboardingAuth.stream.firstWhere(
      (state) => state.status == AuthStatus.authenticated,
    );
    onboardingAuth.add(
      const AuthSessionEstablished(
        SessionContext(account: testAccount, access: UnresolvedAccess()),
      ),
    );
    await ready;
    addTearDown(onboardingAuth.close);
  });

  test('one file occupies its document type until it is deleted', () {
    final state = BusinessRegistrationState(
      view: view('DRAFT'),
      documents: [
        {'documentId': 'existing', 'documentType': 'BUSINESS_REGISTRATION_CERTIFICATE'},
      ],
    );
    expect(state.availableDocumentTypes.map((type) => type['code']), ['DOC_OPTIONAL']);
    final afterDeletion = BusinessRegistrationState(view: view('DRAFT'), documents: const []);
    expect(afterDeletion.availableDocumentTypes, hasLength(2));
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

  testWidgets(
    'all required document types must be present and server changes refresh the missing list',
    (tester) async {
      final partial = view('DRAFT');
      partial['documentChecklist'] = {
        'types': [
          {'code': 'LEGAL', 'name': 'Giấy đăng ký từ SA', 'isRequired': true},
          {'code': 'EXTRA', 'name': 'Chứng chỉ SA bắt buộc', 'isRequired': true},
        ],
        'missingTypes': [
          {'code': 'EXTRA', 'name': 'Chứng chỉ SA bắt buộc'},
        ],
        'isComplete': false,
      };
      adapter.routes['GET $base/reg'] = (_) => (200, partial);
      adapter.routes['GET $base/reg/documents'] = (_) => (
        200,
        [
          {'documentId': '1', 'documentType': 'LEGAL', 'fileName': 'one.pdf'},
          {'documentId': '2', 'documentType': 'LEGAL', 'fileName': 'two.pdf'},
        ],
      );
      await tester.pumpWidget(
        RepositoryProvider.value(
          value: repository,
          child: BlocProvider.value(
            value: onboardingAuth,
            child: const MaterialApp(home: BusinessRegistrationPage(id: 'reg')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Chưa tải'), findsOneWidget);
      final submit = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Nộp hồ sơ'));
      expect(submit.onPressed, isNull);
      final cubit = tester
          .element(find.widgetWithText(FilledButton, 'Nộp hồ sơ'))
          .read<BusinessRegistrationCubit>();
      expect(cubit.state.documentsComplete, isFalse);
      expect(adapter.callsTo('POST $base/reg/submit'), isEmpty);
      partial['documentChecklist'] = {
        'types': [
          {'code': 'LEGAL', 'name': 'Giấy đăng ký từ SA', 'isRequired': true},
          {'code': 'EXTRA', 'name': 'Chứng chỉ SA bắt buộc', 'isRequired': true},
        ],
        'missingTypes': [],
        'isComplete': true,
      };
      await tester.runAsync(() => cubit.load());
      await tester.pumpAndSettle();
      expect(cubit.state.documentsComplete, isTrue);
      expect(
        tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Nộp hồ sơ')).onPressed,
        isNotNull,
      );
    },
  );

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
}

class VerifyRepository extends FakeAuthRepository {
  @override
  Future<void> verifyEmail(String token) async {}
}
