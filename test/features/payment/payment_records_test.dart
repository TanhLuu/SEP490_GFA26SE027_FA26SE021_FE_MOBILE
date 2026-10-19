import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/core/network/json_readers.dart';
import 'package:bizconnect_mobile/features/payment/data/payment_repository.dart';
import 'package:bizconnect_mobile/features/payment/presentation/bloc/payment_cubit.dart';
import 'package:bizconnect_mobile/features/membership/data/membership_repository.dart';
import '../../helpers/fake_http_adapter.dart';

const bill = '/billing-payment/api/billing';
const transaction = <String, dynamic>{
  'paymentTransactionId': 'tx',
  'transactionType': 'PAYMENT',
  'status': 'SUCCEEDED',
  'amount': 100000,
  'verifiedAt': '2026-01-01T00:00:00Z',
};
const receipt = <String, dynamic>{
  'receiptId': 'receipt',
  'invoiceId': 'invoice',
  'paymentTransactionId': 'tx',
  'receiptNumber': 'RC-123',
};

class _Tokens implements AccessTokenSource {
  @override
  Future<String?> validAccessToken() async => 'synthetic';
  @override
  Future<String?> refreshAccessToken() async => 'synthetic-refreshed';
  @override
  Future<void> onAuthenticationLost() async {}
}

class _Attempts implements PaymentAttemptStore {
  @override
  Future<void> remove(String accountId, String invoiceId) async {}
  @override
  Future<Json?> read(String accountId, String invoiceId) async => null;
  @override
  Future<void> write(String accountId, String invoiceId, Json value) async {}
}

class _Adapter extends FakeHttpAdapter {
  _Adapter(super.routes);
  final options = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? stream, Future<void>? cancel) {
    options.add(o);
    return super.fetch(o, stream, cancel);
  }
}

void main() {
  late _Adapter adapter;
  late PaymentCubit cubit;
  setUp(() {
    adapter = _Adapter({
      'GET /company-membership/api/companies/company/memberships/member/package-subscriptions':
          (_) => (
            200,
            [
              {
                'subscription': {
                  'subscriptionId': 'renewal',
                  'status': 'PENDING',
                  'billingInvoiceId': 'invoice',
                },
              },
            ],
          ),
      'GET /company-membership/api/companies/company/memberships/member': (_) =>
          (200, {'membershipId': 'member', 'billingInvoiceId': 'invoice', 'status': 'ACTIVE'}),
      'GET $bill/invoices/invoice/transactions': (_) => (
        200,
        {
          'items': [transaction],
          'pageNumber': 1,
          'total': 1,
        },
      ),
      'GET $bill/invoices/invoice/receipts': (_) => (200, []),
      'GET $bill/receipts/receipt': (_) => (200, receipt),
    });
    final api = ApiClient(
      baseUrl: 'https://gateway.invalid',
      dio: Dio()..httpClientAdapter = adapter,
    )..tokens = _Tokens();
    cubit = PaymentCubit(
      PaymentRepository(api, _Attempts()),
      MembershipRepository(api),
      'account',
      'company',
      'member',
    );
  });
  tearDown(() async => cubit.close());
  test('loads automatically issued receipts in COMPANY scope without a write request', () async {
    adapter.routes['GET $bill/invoices/invoice/receipts'] = (_) => (200, [receipt]);
    await cubit.load();
    expect(cubit.state.receipts, [receipt]);
    expect(cubit.state.member?['status'], 'ACTIVE');
    expect(adapter.options.where((o) => o.method == 'POST'), isEmpty);
    final request = adapter.options.singleWhere((o) => o.path.endsWith('/receipts'));
    expect(request.queryParameters, {'iamScopeType': 'COMPANY', 'iamScopeId': 'company'});
  });
  test('receipt read failure is retried by refreshing server state without issuing one', () async {
    adapter.routes['GET $bill/invoices/invoice/receipts'] = (_) => (503, {'code': 'UNAVAILABLE'});
    await cubit.load();
    expect(cubit.state.failure, isNotNull);
    adapter.routes['GET $bill/invoices/invoice/receipts'] = (_) => (200, [receipt]);
    await cubit.load();
    expect(cubit.state.failure, isNull);
    expect(cubit.state.receipts, [receipt]);
    expect(adapter.options.where((o) => o.method == 'POST'), isEmpty);
  });
  test('active membership without a pending purchase does not revive its old invoice', () async {
    adapter.routes['GET /company-membership/api/companies/company/memberships/member/package-subscriptions'] =
        (_) => (200, []);
    await cubit.load();
    expect(cubit.state.member?['status'], 'ACTIVE');
    expect(cubit.state.member?['paymentInvoiceId'], isNull);
    expect(cubit.state.transactions, isEmpty);
    expect(adapter.callsTo('GET $bill/invoices/invoice/transactions'), isEmpty);
  });
  test('loads receipt details and clears stale detail on authorization failure', () async {
    await cubit.inspectReceipt('receipt');
    expect(adapter.options.last.queryParameters['iamScopeType'], 'COMPANY');
    adapter.routes['GET $bill/receipts/receipt'] = (_) => (403, {'code': 'FORBIDDEN'});
    await cubit.inspectReceipt('receipt');
    expect(cubit.state.selectedRecord, isNull);
    expect(cubit.state.failure, isNotNull);
  });
}
