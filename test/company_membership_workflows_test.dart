import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/auth/access_context.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/core/network/json_readers.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/company/data/company_repository.dart';
import 'package:bizconnect_mobile/features/company/presentation/bloc/company_cubit.dart';
import 'package:bizconnect_mobile/features/membership/data/membership_repository.dart';
import 'package:bizconnect_mobile/features/membership/presentation/bloc/membership_cubits.dart';
import 'package:bizconnect_mobile/features/membership/presentation/bloc/intake_cubit.dart';
import 'package:bizconnect_mobile/features/membership/presentation/bloc/association_directory_cubit.dart';
import 'package:bizconnect_mobile/features/payment/data/payment_repository.dart';
import 'package:bizconnect_mobile/features/payment/presentation/bloc/payment_cubit.dart';
import 'helpers/fake_http_adapter.dart';

const companyId = '11111111-1111-4111-8111-111111111111';
const memberPath = '/company-membership/api/companies/$companyId/memberships/member';
const appPath = '/company-membership/api/membership-applications/app';
const bill = '/billing-payment/api/billing';

class Tokens implements AccessTokenSource {
  int refreshed = 0;
  @override
  Future<String?> validAccessToken() async => 'synthetic';
  @override
  Future<String?> refreshAccessToken() async {
    refreshed++;
    return 'rotated';
  }

  @override
  Future<void> onAuthenticationLost() async {}
}

class Adapter extends FakeHttpAdapter {
  Adapter(super.routes);
  final options = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? stream, Future<void>? cancel) {
    options.add(o);
    return super.fetch(o, stream, cancel);
  }
}

class Attempts implements PaymentAttemptStore {
  Json? value;
  bool failed = false;
  @override
  Future<Json?> read(String a, String i) async => value;
  @override
  Future<void> write(String a, String i, Json v) async {
    if (failed) throw const AppFailure(FailureCategory.unexpected);
    value = Map.of(v);
  }
}

Json application({
  String status = 'DRAFT',
  int version = 4,
  List<Json> requirements = const [],
  List<Json> documents = const [],
  List<Json> requests = const [],
}) => {
  'application': {
    'applicationId': 'app',
    'companyId': companyId,
    'status': status,
    'version': version,
  },
  'requirements': requirements,
  'documents': documents,
  'informationRequests': requests,
};
void main() {
  binaryDocumentTests();
  late Adapter adapter;
  late ApiClient api;
  late Tokens tokens;
  late Attempts attempts;
  late Json member;
  late Json view;
  setUp(() {
    member = {
      'membershipId': 'member',
      'companyId': companyId,
      'status': 'PENDING_FEE',
      'billingInvoiceId': 'invoice',
      'version': 8,
    };
    view = application();
    adapter = Adapter({
      'GET $memberPath': (_) => (200, member),
      'GET $memberPath/contacts': (_) => (200, []),
      'GET $memberPath/change-requests': (_) => (200, {'items': [], 'total': 0, 'page': 1}),
      'GET $memberPath/offers': (_) => (200, {'items': [], 'total': 0, 'page': 1}),
      'GET $appPath': (_) => (200, view),
      'GET $bill/invoices/invoice/transactions': (_) =>
          (200, {'items': [], 'total': 0, 'pageNumber': 1}),
      'GET $bill/invoices/invoice/receipts': (_) => (200, []),
      'GET $bill/invoices/invoice/refunds': (_) => (200, []),
      'GET $bill/payment-intents/intent': (_) => (
        200,
        {
          'intent': {'status': 'PENDING'},
          'invoice': {'status': 'ISSUED'},
        },
      ),
    });
    final dio = Dio()..httpClientAdapter = adapter;
    api = ApiClient(baseUrl: 'https://gateway.invalid', dio: dio);
    tokens = Tokens();
    api.tokens = tokens;
    attempts = Attempts();
  });
  PaymentCubit payment() => PaymentCubit(
    PaymentRepository(api, attempts),
    MembershipRepository(api),
    'account',
    companyId,
    'member',
  );
  const companyAccess = 'GET /iam/api/accounts/me/company-access';
  Json owner({String type = 'SYSTEM', Object? scopeId = companyId}) => {
    'scopeType': 'COMPANY',
    'scopeId': scopeId,
    'roles': [
      {'type': type, 'code': 'BUSINESS_OWNER'},
    ],
    'permissions': <String>[],
    'mfaVerified': false,
  };
  test('no IAM company access (204) keeps owner authority pending', () async {
    adapter.routes[companyAccess] = (_) => (204, null);
    expect(await CompanyRepository(api).discoverOwner(), isNull);
  });
  test('company access without a SYSTEM owner role or Company ID is not promoted', () async {
    adapter.routes[companyAccess] = (_) => (200, owner(type: 'CUSTOM'));
    expect(await CompanyRepository(api).discoverOwner(), isNull);
    adapter.routes[companyAccess] = (_) => (200, owner(scopeId: null));
    expect(await CompanyRepository(api).discoverOwner(), isNull);
  });
  test('IAM company access resolves the owner Company without a supplied reference', () async {
    adapter.routes[companyAccess] = (_) => (200, owner());
    final access = await CompanyRepository(api).discoverOwner();
    expect(access?.role, SystemRole.businessOwner);
    expect(access?.scopeId, companyId);
    expect(adapter.options.last.queryParameters, isEmpty);
  });
  test('session resolver checks PLATFORM first, then IAM company access', () async {
    adapter.routes['GET /iam/api/accounts/me/permissions'] = (_) =>
        (200, {'scopeType': 'PLATFORM', 'scopeId': null, 'roles': []});
    adapter.routes[companyAccess] = (_) => (204, null);
    expect(await IamAccessResolver(api).resolve(), isA<UnresolvedAccess>());
    adapter.routes[companyAccess] = (_) => (200, owner());
    final access = await IamAccessResolver(api).resolve();
    expect(access, isA<ResolvedAccess>());
    expect((access as ResolvedAccess).scopeId, companyId);
  });
  test('company child write reloads parent version before next write', () async {
    var version = 2;
    adapter.routes['GET /company-membership/api/companies/$companyId'] = (_) => (
      200,
      {
        'company': {'version': version},
      },
    );
    adapter.routes['POST /company-membership/api/companies/$companyId/contacts'] = (r) {
      expect(jsonObject(r.body)['version'], version);
      version++;
      return (200, {});
    };
    final cubit = CompanyCubit(CompanyRepository(api), companyId);
    await cubit.load();
    await cubit.save('contacts', null, {'value': 'first'});
    await cubit.save('contacts', null, {'value': 'second'});
    expect(version, 4);
    expect(cubit.state.writable, isTrue);
    await cubit.close();
  });
  test('company conflict blocks repeated writes until explicit reload', () async {
    adapter.routes['GET /company-membership/api/companies/$companyId'] = (_) => (
      200,
      {
        'company': {'version': 2},
      },
    );
    const route = 'POST /company-membership/api/companies/$companyId/contacts';
    adapter.routes[route] = (_) => (409, {'code': 'CONCURRENCY_CONFLICT'});
    final cubit = CompanyCubit(CompanyRepository(api), companyId);
    await cubit.load();
    await cubit.save('contacts', null, {});
    await cubit.save('contacts', null, {});
    expect(adapter.callsTo(route).length, 1);
    expect(cubit.state.reloadRequired, isTrue);
    await cubit.load();
    expect(cubit.state.writable, isTrue);
    await cubit.close();
  });
  test('delete company link sends parent version in body', () async {
    const route = 'DELETE /company-membership/api/companies/$companyId/industries/industry';
    adapter.routes[route] = (_) => (204, null);
    await CompanyRepository(api).remove(companyId, 'industries', 'industry', 3);
    expect(adapter.callsTo(route).single.body, {'version': 3});
  });
  test('mutation 401 rotates session without replaying company write', () async {
    const route = 'POST /company-membership/api/companies/$companyId/contacts';
    adapter.routes[route] = (_) => (401, {'code': 'UNAUTHENTICATED'});
    await expectLater(
      CompanyRepository(api).save(companyId, 'contacts', null, {}, 3),
      throwsA(isA<AppFailure>()),
    );
    expect(adapter.callsTo(route).length, 1);
    expect(tokens.refreshed, 1);
  });
  test('required historical information snapshot blocks submit', () async {
    view = application(
      requirements: [
        {
          'applicationRequirementId': 'r',
          'isRequiredSnapshot': true,
          'requirementTypeSnapshot': 'INFORMATION',
          'responseText': ' ',
        },
      ],
    );
    final cubit = ApplicationCubit(MembershipRepository(api), companyId, 'app');
    await cubit.load();
    await cubit.submit();
    expect(cubit.state.canSubmit, isFalse);
    expect(adapter.callsTo('POST $appPath/submit'), isEmpty);
    await cubit.close();
  });
  test('document metadata must link the required snapshot', () {
    final s = ApplicationState(
      view: application(
        requirements: [
          {
            'applicationRequirementId': 'r',
            'isRequiredSnapshot': true,
            'requirementTypeSnapshot': 'DOCUMENT',
          },
        ],
        documents: [
          {'applicationRequirementId': 'other'},
        ],
      ),
    );
    expect(s.complete, isFalse);
  });
  test('resubmit waits for every open information request', () {
    final s = ApplicationState(
      view: application(
        status: 'NEED_MORE_INFO',
        requests: [
          {'status': 'OPEN'},
        ],
      ),
    );
    expect(s.canSubmit, isFalse);
  });
  test('information response uses application version and reloads state', () async {
    view = application(
      status: 'NEED_MORE_INFO',
      requests: [
        {'status': 'OPEN'},
      ],
    );
    adapter.routes['POST $appPath/information-requests/info/respond'] = (r) {
      expect(r.body, {'responseMessage': 'answer', 'version': 4});
      view = application(
        status: 'NEED_MORE_INFO',
        version: 5,
        requests: [
          {'status': 'RESPONDED'},
        ],
      );
      return (200, {});
    };
    adapter.routes['POST $appPath/resubmit'] = (r) {
      expect(r.body, {'version': 5});
      view = application(status: 'SUBMITTED', version: 6);
      return (200, {});
    };
    final cubit = ApplicationCubit(MembershipRepository(api), companyId, 'app');
    await cubit.load();
    await cubit.respond('info', 'answer');
    await cubit.submit();
    expect(cubit.state.application['status'], 'SUBMITTED');
    await cubit.close();
  });
  test('application from another company is forbidden', () async {
    view = application();
    view['application'] = {...jsonObject(view['application']), 'companyId': 'other'};
    final cubit = ApplicationCubit(MembershipRepository(api), companyId, 'app');
    await cubit.load();
    expect(cubit.state.failure?.category, FailureCategory.forbidden);
    expect(cubit.state.editable, isFalse);
    await cubit.close();
  });
  test('invitation acceptance exposes draft application without activating member', () async {
    adapter.routes['POST /company-membership/api/companies/$companyId/membership-invitations/inv/accept'] =
        (_) => (200, {'application': view});
    final cubit = MembershipListCubit(MembershipRepository(api), companyId, invitations: true);
    await cubit.respond('inv', true);
    expect(cubit.state.acceptedApplicationId, 'app');
    expect(member['status'], 'PENDING_FEE');
    await cubit.close();
  });
  test('options hints do not activate membership during draft creation', () async {
    adapter.routes['GET /company-membership/api/companies/$companyId/associations/$companyId/membership-options'] =
        (_) => (200, {'tiers': [], 'authoritativeFeeStatus': 'NOT_VERIFIED'});
    adapter.routes['POST /company-membership/api/companies/$companyId/membership-applications'] =
        (_) => (200, view);
    final cubit = IntakeCubit(MembershipRepository(api), companyId);
    await cubit.lookup(companyId);
    await cubit.create(null);
    expect(cubit.state.createdId, 'app');
    expect(member['status'], 'PENDING_FEE');
    await cubit.close();
  });
  test(
    'owner picks an ACTIVE association from the directory; its ID drives options and draft',
    () async {
      const tenant = '22222222-2222-4222-8222-222222222222';
      adapter.routes['GET /platform-tenant/api/associations'] = (_) => (
        200,
        {
          'items': [
            {'tenantId': tenant, 'displayName': 'Hiệp hội A', 'shortName': 'HHA'},
          ],
          'page': 1,
          'pageSize': 20,
          'totalCount': 1,
          'totalPages': 1,
        },
      );
      adapter.routes['GET /company-membership/api/companies/$companyId/associations/$tenant/membership-options'] =
          (_) => (200, {'tiers': []});
      adapter.routes['POST /company-membership/api/companies/$companyId/membership-applications'] =
          (r) => (200, view);
      final repository = MembershipRepository(api);
      final directory = await repository.associations('Hiệp');
      expect(adapter.options.last.queryParameters['search'], 'Hiệp');
      final chosen = textOf(directory.items.single, 'tenantId');
      final cubit = IntakeCubit(repository, companyId);
      await cubit.lookup(chosen);
      await cubit.create(null);
      expect(cubit.state.createdId, 'app');
      expect(jsonObject(adapter.requests.last.body)['tenantId'], tenant);
      await cubit.close();
    },
  );
  test('deferred paid change locks mutation and preserves backend status', () async {
    adapter.routes['POST $memberPath/change-requests'] = (_) =>
        (409, {'code': 'FINANCIAL_RECALCULATION_CONTRACT_DEFERRED'});
    final cubit = MemberDetailCubit(MembershipRepository(api), companyId, 'member');
    await cubit.load();
    await cubit.createChange({'requestType': 'UPGRADE_TIER'});
    expect(cubit.state.failure?.code, 'FINANCIAL_RECALCULATION_CONTRACT_DEFERRED');
    expect(cubit.state.member?['status'], 'PENDING_FEE');
    expect(cubit.state.writable, isFalse);
    await cubit.close();
  });
  test('offer action uses membership version', () async {
    member = {...member, 'status': 'ACTIVE'};
    adapter.routes['POST $memberPath/offers/offer/activate'] = (r) {
      expect(r.body, {'version': 8});
      return (200, {});
    };
    final cubit = MemberDetailCubit(MembershipRepository(api), companyId, 'member');
    await cubit.load();
    await cubit.transitionOffer('offer', 'activate');
    expect(adapter.callsTo('POST $memberPath/offers/offer/activate').length, 1);
    await cubit.close();
  });
  test(
    'payment persists id before POST and sends only clientRequestId with IAM selector',
    () async {
      adapter.routes['POST $bill/invoices/invoice/payment-intents'] = (r) {
        expect(r.body, {'clientRequestId': attempts.value?['clientRequestId']});
        return (
          200,
          {
            'intent': {'paymentIntentId': 'intent'},
            'payUrl': 'https://provider.invalid/pay',
          },
        );
      };
      final cubit = payment();
      await cubit.load();
      await cubit.launch();
      expect(adapter.options.firstWhere((o) => o.method == 'POST').queryParameters, {
        'iamScopeType': 'COMPANY',
        'iamScopeId': companyId,
      });
      expect(cubit.state.member?['status'], 'PENDING_FEE');
      expect(cubit.state.status?['intent'], {'status': 'PENDING'});
      await cubit.close();
    },
  );
  test('lost payment response recovers same request instead of recreating', () async {
    var calls = 0;
    final ids = <Object?>[];
    adapter.routes['POST $bill/invoices/invoice/payment-intents'] = (r) {
      ids.add(jsonObject(r.body)['clientRequestId']);
      return ++calls == 1
          ? (503, {'code': 'UNAVAILABLE'})
          : (
              200,
              {
                'intent': {'paymentIntentId': 'intent'},
              },
            );
    };
    final cubit = payment();
    await cubit.load();
    await cubit.launch();
    await cubit.launch();
    expect(calls, 1);
    await cubit.launch(recover: true);
    expect(calls, 2);
    expect(ids.first, ids.last);
    expect(cubit.state.payUrl, isNull);
    await cubit.close();
  });
  test('failed attempt persistence prevents provider launch', () async {
    attempts.failed = true;
    final cubit = payment();
    await cubit.load();
    await cubit.launch();
    expect(adapter.callsTo('POST $bill/invoices/invoice/payment-intents'), isEmpty);
    await cubit.close();
  });
  test('provider refresh reloads authoritative membership ACTIVE', () async {
    attempts.value = {'clientRequestId': 'request', 'paymentIntentId': 'intent'};
    adapter.routes['POST $bill/payment-intents/intent/refresh'] = (_) {
      member = {...member, 'status': 'ACTIVE'};
      return (200, {});
    };
    final cubit = payment();
    await cubit.load();
    expect(cubit.state.member?['status'], 'PENDING_FEE');
    await cubit.refresh();
    expect(cubit.state.member?['status'], 'ACTIVE');
    await cubit.close();
  });
  test('refund and receipt metadata never infer membership cancellation or file', () async {
    adapter.routes['GET $bill/invoices/invoice/refunds'] = (_) => (
      200,
      [
        {'status': 'SUCCEEDED'},
      ],
    );
    adapter.routes['GET $bill/invoices/invoice/receipts'] = (_) => (
      200,
      [
        {'receiptNumber': 'RC-test', 'objectKey': null},
      ],
    );
    final cubit = payment();
    await cubit.load();
    expect(cubit.state.refunds.single['status'], 'SUCCEEDED');
    expect(cubit.state.receipts.single['objectKey'], isNull);
    expect(cubit.state.member?['status'], 'PENDING_FEE');
    await cubit.close();
  });
  test('payment without invoice does not call generic owner invoice API', () async {
    member = {...member, 'billingInvoiceId': null};
    final cubit = payment();
    await cubit.load();
    await cubit.launch();
    expect(cubit.state.canLaunch, isFalse);
    expect(adapter.requests.any((r) => r.path.startsWith(bill)), isFalse);
    await cubit.close();
  });

  test('association directory loads subsequent pages and resets server search', () async {
    adapter.routes['GET $associationDirectoryApi'] = (_) {
      final request = adapter.options.last;
      final page = request.queryParameters['page'] as int;
      final term = request.queryParameters['search'];
      return (
        200,
        {
          'items': [
            {'tenantId': term == null ? 'tenant-$page' : 'searched', 'displayName': 'Association'},
          ],
          'page': page,
          'pageSize': 20,
          'totalCount': term == null ? 21 : 1,
          'totalPages': term == null ? 2 : 1,
        },
      );
    };
    final directory = AssociationDirectoryCubit(MembershipRepository(api));
    await directory.load();
    expect(directory.state.hasMore, isTrue);
    await directory.load(more: true);
    expect(directory.state.items.map((r) => r['tenantId']), ['tenant-1', 'tenant-2']);
    expect(directory.state.hasMore, isFalse);
    await directory.load(search: '  name  ');
    expect(directory.state.page, 1);
    expect(directory.state.items.single['tenantId'], 'searched');
    expect(adapter.options.last.queryParameters, {'search': 'name', 'page': 1, 'pageSize': 20});
    await directory.close();
  });
}

void binaryDocumentTests() {
  test(
    'owner evidence uses authenticated multipart upload and replacement without replay on 401',
    () async {
      final adapter = Adapter({});
      final dio = Dio()..httpClientAdapter = adapter;
      final api = ApiClient(baseUrl: 'http://test', dio: dio);
      final tokens = Tokens();
      api.tokens = tokens;
      final repository = MembershipRepository(api);
      const route = 'POST $appPath/documents/upload';
      adapter.routes[route] = (r) {
        expect(r.authorization, 'Bearer synthetic');
        final form = r.body as FormData;
        expect(Map.fromEntries(form.fields)['version'], '7');
        expect(Map.fromEntries(form.fields)['applicationRequirementId'], 'requirement');
        expect(form.files.single.value.filename, 'evidence.pdf');
        expect(form.files.single.value.length, 8);
        return (201, {});
      };
      await repository.saveDocument(
        'app',
        null,
        {'documentType': 'EVIDENCE', 'applicationRequirementId': 'requirement'},
        7,
        Uint8List.fromList('%PDF-1.7'.codeUnits),
        'evidence.pdf',
        'application/pdf',
      );
      const replacement = 'PUT $appPath/documents/doc/upload';
      adapter.routes[replacement] = (_) => (401, {'code': 'UNAUTHORIZED'});
      await expectLater(
        repository.saveDocument(
          'app',
          'doc',
          {'documentType': 'EVIDENCE'},
          8,
          Uint8List.fromList('%PDF-1.7'.codeUnits),
          'evidence.pdf',
          'application/pdf',
        ),
        throwsA(isA<AppFailure>()),
      );
      expect(adapter.callsTo(replacement).length, 1);
      expect(tokens.refreshed, 1);
      expect(adapter.options.first.contentType, contains('multipart/form-data'));
    },
  );
}
