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
      'GET $bill/invoices/invoice/refunds': (_) => (200, []),
      'POST $bill/invoices/invoice/transactions/tx/receipt': (_) => (200, receipt),
      'GET $bill/receipts/receipt': (_) => (200, receipt),
      'GET $bill/refunds/refund': (_) =>
          (200, {'refundId': 'refund', 'amount': 10000, 'status': 'SUCCEEDED'}),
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
  test(
    'issues receipt with COMPANY scope and refreshes without changing membership status',
    () async {
      await cubit.load();
      adapter.routes['POST $bill/invoices/invoice/transactions/tx/receipt'] = (_) {
        adapter.routes['GET $bill/invoices/invoice/receipts'] = (_) => (200, [receipt]);
        return (200, receipt);
      };
      await cubit.issueReceipt(transaction);
      expect(cubit.state.selectedRecord?['receiptNumber'], 'RC-123');
      expect(cubit.state.member?['status'], 'ACTIVE');
      expect(cubit.state.receipts, [receipt]);
      final request = adapter.options.singleWhere((o) => o.method == 'POST');
      expect(request.queryParameters, {'iamScopeType': 'COMPANY', 'iamScopeId': 'company'});
      expect(request.data, isNull);
      expect(cubit.canIssueReceipt(transaction), isFalse);
    },
  );
  test('suppresses duplicate in-flight issuance and unverified payments', () async {
    await cubit.load();
    await cubit.issueReceipt({...transaction, 'verifiedAt': null});
    expect(adapter.callsTo('POST $bill/invoices/invoice/transactions/tx/receipt'), isEmpty);
    await Future.wait([cubit.issueReceipt(transaction), cubit.issueReceipt(transaction)]);
    expect(adapter.callsTo('POST $bill/invoices/invoice/transactions/tx/receipt'), hasLength(1));
  });
  test('retains data on failure and allows retry after refreshing authoritative state', () async {
    await cubit.load();
    adapter.routes['POST $bill/invoices/invoice/transactions/tx/receipt'] = (_) =>
        (409, {'code': 'PAYMENT_INVOICE_MISMATCH'});
    await cubit.issueReceipt(transaction);
    expect(cubit.state.failure, isNotNull);
    expect(cubit.state.transactions, [transaction]);
    expect(cubit.state.selectedRecord, isNull);
    adapter.routes['POST $bill/invoices/invoice/transactions/tx/receipt'] = (_) => (200, receipt);
    await cubit.load();
    await cubit.issueReceipt(transaction);
    expect(cubit.state.failure, isNull);
    expect(cubit.state.selectedRecord, receipt);
  });
  test('keeps confirmed receipt if list refresh fails after issuance', () async {
    await cubit.load();
    adapter.routes['GET $bill/invoices/invoice/receipts'] = (_) => (503, {'code': 'UNAVAILABLE'});
    await cubit.issueReceipt(transaction);
    expect(cubit.state.selectedRecord, receipt);
    expect(cubit.state.failure, isNotNull);
  });
  test(
    'loads receipt and refund details and clears stale detail on authorization failure',
    () async {
      await cubit.inspectRecord('receipt', receipt: true);
      expect(cubit.state.recordKind, 'receipt');
      await cubit.inspectRecord('refund', receipt: false);
      expect(cubit.state.selectedRecord?['amount'], 10000);
      expect(adapter.options.last.queryParameters['iamScopeType'], 'COMPANY');
      adapter.routes['GET $bill/receipts/receipt'] = (_) => (403, {'code': 'FORBIDDEN'});
      await cubit.inspectRecord('receipt', receipt: true);
      expect(cubit.state.selectedRecord, isNull);
      expect(cubit.state.failure, isNotNull);
    },
  );
}
