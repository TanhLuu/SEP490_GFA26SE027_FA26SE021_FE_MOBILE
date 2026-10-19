import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/features/membership/presentation/workflow_messages.dart';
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
  @override
  Future<void> remove(String a, String i) async {
    value = null;
  }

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

Json application({String status = 'DRAFT', int version = 4}) => {
  'application': {
    'applicationId': 'app',
    'companyId': companyId,
    'status': status,
    'version': version,
  },
  'company': {'status': 'ACTIVE'},
  'approvedBusinessRegistration': {'status': 'APPROVED', 'documents': []},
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
      'GET $memberPath/package-subscriptions': (_) => (200, []),
      'GET $appPath': (_) => (200, view),
      'GET $bill/invoices/invoice/transactions': (_) =>
          (200, {'items': [], 'total': 0, 'pageNumber': 1}),
      'GET $bill/invoices/invoice/receipts': (_) => (200, []),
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
    adapter.routes['PUT /company-membership/api/companies/$companyId/industries/industry'] = (r) {
      expect(jsonObject(r.body)['version'], version);
      version++;
      return (200, {});
    };
    final cubit = CompanyCubit(CompanyRepository(api), companyId);
    await cubit.load();
    await cubit.save('industries', 'industry', {'value': 'first'});
    await cubit.save('industries', 'industry', {'value': 'second'});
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
    const route = 'PUT /company-membership/api/companies/$companyId/industries/industry';
    adapter.routes[route] = (_) => (409, {'code': 'CONCURRENCY_CONFLICT'});
    final cubit = CompanyCubit(CompanyRepository(api), companyId);
    await cubit.load();
    await cubit.save('industries', 'industry', {});
    await cubit.save('industries', 'industry', {});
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
    const route = 'PUT /company-membership/api/companies/$companyId/industries/industry';
    adapter.routes[route] = (_) => (401, {'code': 'UNAUTHENTICATED'});
    await expectLater(
      CompanyRepository(api).save(companyId, 'industries', 'industry', {}, 3),
      throwsA(isA<AppFailure>()),
    );
    expect(adapter.callsTo(route).length, 1);
    expect(tokens.refreshed, 1);
  });
  test('business without SA-approved registration cannot submit', () async {
    view = application();
    view['approvedBusinessRegistration'] = null;
    final cubit = ApplicationCubit(MembershipRepository(api), companyId, 'app');
    await cubit.load();
    await cubit.submit();
    expect(cubit.state.canSubmit, isFalse);
    expect(adapter.callsTo('POST $appPath/submit'), isEmpty);
    await cubit.close();
  });
  test('only DRAFT with an SA-approved registration can submit', () {
    expect(ApplicationState(view: application()).canSubmit, isTrue);
    expect(ApplicationState(view: application(status: 'SUBMITTED')).canSubmit, isFalse);
    expect(ApplicationState(view: application(status: 'REJECTED')).canSubmit, isFalse);
  });
  test('submit uses join request version without another dossier', () async {
    view = application();
    adapter.routes['POST $appPath/submit'] = (r) {
      expect(r.body, {'version': 4});
      view = application(status: 'SUBMITTED', version: 5);
      return (200, {});
    };
    final cubit = ApplicationCubit(MembershipRepository(api), companyId, 'app');
    await cubit.load();
    await cubit.submit();
    expect(cubit.state.application['status'], 'SUBMITTED');
    expect(adapter.callsTo('POST $appPath/information-requests/info/respond'), isEmpty);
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
  test('invitation acceptance exposes submitted application without activating member', () async {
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
        (_) => (200, {'packages': [], 'authoritativeFeeStatus': 'NOT_VERIFIED'});
    adapter.routes['POST /company-membership/api/companies/$companyId/membership-applications'] =
        (_) => (200, view);
    final cubit = IntakeCubit(MembershipRepository(api), companyId);
    await cubit.lookup(companyId);
    await cubit.create();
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
          (_) => (200, {'packages': []});
      adapter.routes['POST /company-membership/api/companies/$companyId/membership-applications'] =
          (r) => (200, view);
      final repository = MembershipRepository(api);
      final directory = await repository.associations('Hiệp');
      expect(adapter.options.last.queryParameters['search'], 'Hiệp');
      final chosen = textOf(directory.items.single, 'tenantId');
      final cubit = IntakeCubit(repository, companyId);
      await cubit.lookup(chosen);
      await cubit.create();
      expect(cubit.state.createdId, 'app');
      expect(jsonObject(adapter.requests.last.body)['tenantId'], tenant);
      await cubit.close();
    },
  );
  test('leaving reloads the server state and never creates an approval request', () async {
    member = {...member, 'status': 'ACTIVE'};
    adapter.routes['POST $memberPath/leave'] = (request) {
      expect(request.body, {'version': member['version']});
      member = {...member, 'status': 'CANCELLED'};
      return (200, member);
    };
    final cubit = MemberDetailCubit(MembershipRepository(api), companyId, 'member');
    await cubit.load();
    await cubit.leave();
    expect(cubit.state.member?['status'], 'CANCELLED');
    await cubit.leave();
    expect(adapter.callsTo('POST $memberPath/leave'), hasLength(1));
    expect(adapter.requests.any((r) => r.path.contains('change-requests')), isFalse);
    await cubit.close();
  });
  test('pending payment blocks leaving and requires an authoritative reload', () async {
    adapter.routes['POST $memberPath/leave'] = (_) =>
        (409, {'code': 'MEMBERSHIP_PAYMENT_IN_PROGRESS'});
    final cubit = MemberDetailCubit(MembershipRepository(api), companyId, 'member');
    await cubit.load();
    await cubit.leave();
    expect(cubit.state.failure?.code, 'MEMBERSHIP_PAYMENT_IN_PROGRESS');
    expect(cubit.state.member?['status'], 'PENDING_FEE');
    expect(cubit.state.writable, isFalse);
    await cubit.leave();
    expect(adapter.callsTo('POST $memberPath/leave'), hasLength(1));
    await cubit.close();
  });
  test('leaving after a pending purchase cancels it with the reason on a fresh version', () async {
    adapter.routes['POST $memberPath/leave'] = (request) {
      final body = jsonObject(request.body);
      if (body['cancelPendingPurchase'] != true) {
        member = {...member, 'version': 9};
        return (409, {'code': 'MEMBERSHIP_PAYMENT_IN_PROGRESS'});
      }
      expect(body, {'version': 9, 'cancelPendingPurchase': true});
      member = {...member, 'status': 'CANCELLED', 'version': 11};
      return (200, member);
    };
    final cubit = MemberDetailCubit(MembershipRepository(api), companyId, 'member');
    await cubit.load();
    await cubit.leave();
    expect(cubit.state.failure?.code, 'MEMBERSHIP_PAYMENT_IN_PROGRESS');
    await cubit.leaveCancellingPending();
    expect(cubit.state.member?['status'], 'CANCELLED');
    expect(cubit.state.failure, isNull);
    await cubit.close();
  });
  test('collected money keeps the membership and explains why', () async {
    adapter.routes['POST $memberPath/leave'] = (_) =>
        (409, {'code': 'PACKAGE_PAYMENT_ALREADY_COLLECTED'});
    final cubit = MemberDetailCubit(MembershipRepository(api), companyId, 'member');
    await cubit.load();
    await cubit.leaveCancellingPending();
    expect(cubit.state.failure?.code, 'PACKAGE_PAYMENT_ALREADY_COLLECTED');
    expect(workflowFailure(cubit.state.failure!), contains('không thể hủy'));
    expect(cubit.state.member?['status'], 'PENDING_FEE');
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
  test('continuing a payment asks again with the same saved key and opens its link', () async {
    attempts.value = {'clientRequestId': 'request', 'paymentIntentId': 'intent'};
    final ids = <Object?>[];
    adapter.routes['POST $bill/invoices/invoice/payment-intents'] = (r) {
      ids.add(jsonObject(r.body)['clientRequestId']);
      return (
        200,
        {
          'intent': {'paymentIntentId': 'intent', 'status': 'PENDING'},
          'payUrl': 'https://provider.invalid/pay',
        },
      );
    };
    final cubit = payment();
    await cubit.load();
    expect(cubit.state.canLaunch, isFalse);
    expect(cubit.state.canResume, isTrue);
    expect(await cubit.resume(), 'https://provider.invalid/pay');
    expect(ids, ['request']);
    expect(attempts.value?['clientRequestId'], 'request');
    await cubit.close();
  });
  test('a link cancelled at PayOS is not opened and a new attempt uses a new key', () async {
    attempts.value = {'clientRequestId': 'request', 'paymentIntentId': 'intent'};
    var intentStatus = 'PENDING';
    adapter.routes['GET $bill/payment-intents/intent'] = (_) => (
      200,
      {
        'intent': {'status': intentStatus},
        'invoice': {'status': 'ISSUED'},
      },
    );
    final ids = <Object?>[];
    adapter.routes['POST $bill/invoices/invoice/payment-intents'] = (r) {
      final id = jsonObject(r.body)['clientRequestId'];
      ids.add(id);
      if (id == 'request') {
        intentStatus = 'CANCELLED';
        return (
          200,
          {
            'intent': {'paymentIntentId': 'intent', 'status': 'CANCELLED'},
          },
        );
      }
      adapter.routes['GET $bill/payment-intents/next'] = (_) => (
        200,
        {
          'intent': {'status': 'PENDING'},
          'invoice': {'status': 'ISSUED'},
        },
      );
      return (
        200,
        {
          'intent': {'paymentIntentId': 'next', 'status': 'PENDING'},
          'payUrl': 'https://provider.invalid/new',
        },
      );
    };
    final cubit = payment();
    await cubit.load();
    expect(await cubit.resume(), isNull);
    expect(cubit.state.canResume, isFalse);
    expect(cubit.state.canRestart, isTrue);
    expect(await cubit.restart(), 'https://provider.invalid/new');
    expect(ids.first, 'request');
    expect(ids.last, isNot('request'));
    expect(attempts.value?['paymentIntentId'], 'next');
    await cubit.close();
  });
  test('a paid or void fee never offers another attempt', () async {
    attempts.value = {'clientRequestId': 'request', 'paymentIntentId': 'intent'};
    adapter.routes['GET $bill/payment-intents/intent'] = (_) => (
      200,
      {
        'intent': {'status': 'EXPIRED'},
        'invoice': {'status': 'VOID'},
      },
    );
    final cubit = payment();
    await cubit.load();
    expect(cubit.state.canRestart, isFalse);
    expect(cubit.state.canResume, isFalse);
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
  test('reopening a known checkout recovers the URL and server request identity', () async {
    attempts.value = {'clientRequestId': 'request', 'paymentIntentId': 'intent'};
    adapter.routes['POST $bill/invoices/invoice/payment-intents'] = (_) => (
      200,
      {
        'intent': {'paymentIntentId': 'intent', 'clientRequestId': 'server-request'},
        'payUrl': 'https://pay.payos.vn/web/recovered',
      },
    );
    final cubit = payment();
    await cubit.load();
    await cubit.launch(recover: true);
    expect(cubit.state.payUrl, 'https://pay.payos.vn/web/recovered');
    expect(attempts.value?['clientRequestId'], 'server-request');
    expect(adapter.callsTo('POST $bill/invoices/invoice/payment-intents'), hasLength(1));
    await cubit.close();
  });
  for (final terminal in ['FAILED', 'CANCELLED', 'EXPIRED']) {
    test('backend-confirmed $terminal clears the reference only without collected funds', () async {
      attempts.value = {'clientRequestId': 'request', 'paymentIntentId': 'intent'};
      adapter.routes['GET $bill/payment-intents/intent'] = (_) => (
        200,
        {
          'intent': {'status': terminal, 'providerAmountPaid': 0},
          'invoice': {'status': 'ISSUED', 'remainingAmount': 1000},
        },
      );
      final cubit = payment();
      await cubit.load();
      expect(cubit.state.canRestart, isTrue);
      expect(attempts.value, isNull);
      await cubit.close();
    });
  }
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
  test('receipt metadata never infer membership cancellation or file', () async {
    adapter.routes['GET $bill/invoices/invoice/receipts'] = (_) => (
      200,
      [
        {'receiptNumber': 'RC-test', 'objectKey': null},
      ],
    );
    final cubit = payment();
    await cubit.load();
    expect(cubit.state.receipts.single['objectKey'], isNull);
    expect(cubit.state.member?['status'], 'PENDING_FEE');
    await cubit.close();
  });
  test('PayOS void reconciles pending package before clearing the old checkout', () async {
    attempts.value = {'clientRequestId': 'request', 'paymentIntentId': 'intent'};
    var reconciled = false;
    adapter.routes['GET $memberPath/package-subscriptions'] = (_) => (
      200,
      [
        {
          'subscription': {
            'subscriptionId': 'term',
            'status': reconciled ? 'VOID' : 'PENDING',
            'billingInvoiceId': 'invoice',
          },
        },
      ],
    );
    adapter.routes['GET $bill/payment-intents/intent'] = (_) => (
      200,
      {
        'intent': {'status': 'CANCELLED', 'providerAmountPaid': 0},
        'invoice': {'status': 'VOID'},
      },
    );
    adapter.routes['POST $memberPath/package-subscriptions/term/reconcile'] = (_) {
      reconciled = true;
      member = {...member, 'billingInvoiceId': null};
      return (200, {});
    };
    final cubit = payment();
    await cubit.load();
    expect(cubit.state.failure, isNull);
    expect(cubit.state.member?['paymentPending'], isFalse);
    expect(cubit.state.member?['paymentInvoiceId'], isNull);
    expect(cubit.state.canRestart, isFalse);
    expect(adapter.callsTo('POST $memberPath/package-subscriptions/term/reconcile'), hasLength(1));
    await cubit.close();
  });
  test('a cancelled provider attempt with money cannot offer another payment', () async {
    attempts.value = {'clientRequestId': 'request', 'paymentIntentId': 'intent'};
    adapter.routes['GET $bill/payment-intents/intent'] = (_) => (
      200,
      {
        'intent': {'status': 'CANCELLED', 'providerAmountPaid': 1000},
        'invoice': {'status': 'ISSUED'},
      },
    );
    final cubit = payment();
    await cubit.load();
    expect(cubit.state.canRestart, isFalse);
    expect(cubit.state.canLaunch, isFalse);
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
    'downloads the existing SA-approved business document through the authenticated join scope',
    () async {
      final adapter = Adapter({});
      final dio = Dio()..httpClientAdapter = adapter;
      final api = ApiClient(baseUrl: 'http://test', dio: dio)..tokens = Tokens();
      const route = 'GET $appPath/approved-business-documents/doc/download';
      adapter.routes[route] = (request) {
        expect(request.authorization, 'Bearer synthetic');
        return (200, {});
      };
      await MembershipRepository(api).downloadDocument('app', 'doc');
      expect(adapter.callsTo(route), hasLength(1));
    },
  );
}
