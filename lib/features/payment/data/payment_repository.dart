import 'dart:convert';
import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json_readers.dart';

abstract interface class PaymentAttemptStore {
  Future<Json?> read(String accountId, String invoiceId);
  Future<void> write(String accountId, String invoiceId, Json attempt);
}

class SecurePaymentAttemptStore implements PaymentAttemptStore {
  const SecurePaymentAttemptStore();
  static const _storage = FlutterSecureStorage();
  String _key(String accountId, String invoiceId) => 'bizconnect.payment.$accountId.$invoiceId';
  @override
  Future<Json?> read(String accountId, String invoiceId) async {
    final value = await _storage.read(key: _key(accountId, invoiceId));
    return value == null ? null : jsonObject(jsonDecode(value));
  }

  @override
  Future<void> write(String accountId, String invoiceId, Json attempt) =>
      _storage.write(key: _key(accountId, invoiceId), value: jsonEncode(attempt));
}

String newPaymentRequestId() {
  final random = Random.secure();
  final b = List.generate(16, (_) => random.nextInt(256));
  b[6] = (b[6] & 15) | 64;
  b[8] = (b[8] & 63) | 128;
  final hex = b.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

class PaymentRepository {
  const PaymentRepository(this.api, this.attempts);
  final ApiClient api;
  final PaymentAttemptStore attempts;
  static const prefix = '/billing-payment/api/billing';
  Map<String, Object?> scope(String companyId) => {
    'iamScopeType': 'COMPANY',
    'iamScopeId': companyId,
  };
  Future<Json> launch(String companyId, String invoiceId, String requestId) async => jsonObject(
    await api.post(
      '$prefix/invoices/$invoiceId/payment-intents',
      query: scope(companyId),
      body: {'clientRequestId': requestId},
      authenticated: true,
      replayOnUnauthorized: false,
    ),
  );
  Future<Json> status(String companyId, String id) async => jsonObject(
    await api.get('$prefix/payment-intents/$id', query: scope(companyId), authenticated: true),
  );
  Future<void> refresh(String companyId, String id) async => api.post(
    '$prefix/payment-intents/$id/refresh',
    query: scope(companyId),
    authenticated: true,
    replayOnUnauthorized: false,
  );
  Future<ResultPage> transactions(String companyId, String invoiceId, int page) async =>
      ResultPage.fromJson(
        await api.get(
          '$prefix/invoices/$invoiceId/transactions',
          query: {...scope(companyId), 'pageNumber': page, 'pageSize': 20},
          authenticated: true,
        ),
        pageKey: 'pageNumber',
      );
  Future<List<Json>> receipts(String companyId, String invoiceId) async => jsonRows(
    await api.get(
      '$prefix/invoices/$invoiceId/receipts',
      query: scope(companyId),
      authenticated: true,
    ),
  );
  Future<List<Json>> refunds(String companyId, String invoiceId) async => jsonRows(
    await api.get(
      '$prefix/invoices/$invoiceId/refunds',
      query: scope(companyId),
      authenticated: true,
    ),
  );
  Future<Json> issueReceipt(
    String companyId,
    String invoiceId,
    String transactionId,
  ) async => jsonObject(
    await api.post(
      '$prefix/invoices/${Uri.encodeComponent(invoiceId)}/transactions/${Uri.encodeComponent(transactionId)}/receipt',
      query: scope(companyId),
      authenticated: true,
      replayOnUnauthorized: false,
    ),
  );
  Future<Json> receipt(String companyId, String id) async => jsonObject(
    await api.get(
      '$prefix/receipts/${Uri.encodeComponent(id)}',
      query: scope(companyId),
      authenticated: true,
    ),
  );
  Future<Json> refund(String companyId, String id) async => jsonObject(
    await api.get(
      '$prefix/refunds/${Uri.encodeComponent(id)}',
      query: scope(companyId),
      authenticated: true,
    ),
  );
}
