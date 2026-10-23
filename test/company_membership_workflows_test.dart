import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/features/membership/presentation/workflow_messages.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/core/network/json_readers.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/membership/data/membership_repository.dart';
import 'package:bizconnect_mobile/features/membership/presentation/bloc/membership_cubits.dart';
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
}

void binaryDocumentTests() {}
