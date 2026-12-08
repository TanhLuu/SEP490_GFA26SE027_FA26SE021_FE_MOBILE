import 'dart:convert';

import '../domain/payment_repository.dart';
export '../domain/payment_repository.dart';

import 'payment_mapping.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json_readers.dart';

class SecurePaymentAttemptStore implements PaymentAttemptStore {
  const SecurePaymentAttemptStore();
  static const _storage = FlutterSecureStorage();
  String _key(String accountId, String invoiceId) => 'bizconnect.payment.$accountId.$invoiceId';
  @override
  Future<SavedPaymentAttempt?> read(String accountId, String invoiceId) async {
    final value = await _storage.read(key: _key(accountId, invoiceId));
    return value == null ? null : savedAttemptFromJson(jsonObject(jsonDecode(value)));
  }

  @override
  Future<void> write(String accountId, String invoiceId, SavedPaymentAttempt attempt) => _storage
      .write(key: _key(accountId, invoiceId), value: jsonEncode(savedAttemptToJson(attempt)));
  @override
  Future<void> remove(String accountId, String invoiceId) =>
      _storage.delete(key: _key(accountId, invoiceId));
}

class ApiPaymentRepository implements PaymentRepository {
  const ApiPaymentRepository(this.api, this.attempts);
  final ApiClient api;
  @override
  final PaymentAttemptStore attempts;
  static const prefix = '/billing-payment/api/billing';
  Map<String, Object?> scope(String companyId) => {
    'iamScopeType': 'COMPANY',
    'iamScopeId': companyId,
  };
  @override
  Future<PaymentLaunch> launch(String companyId, String invoiceId, String requestId) async =>
      paymentLaunchFromJson(
        jsonObject(
          await api.post(
            '$prefix/invoices/$invoiceId/payment-intents',
            query: scope(companyId),
            body: {'clientRequestId': requestId, 'returnToMobile': true},
            authenticated: true,
            replayOnUnauthorized: false,
          ),
        ),
      );
  @override
  Future<PaymentStatus> status(String companyId, String id) async => paymentStatusFromJson(
    jsonObject(
      await api.get('$prefix/payment-intents/$id', query: scope(companyId), authenticated: true),
    ),
  );
  @override
  Future<void> refresh(String companyId, String id) async => api.post(
    '$prefix/payment-intents/$id/refresh',
    query: scope(companyId),
    authenticated: true,
    replayOnUnauthorized: false,
  );

  /// The Company's own invoices (membership and event fees), also after leaving an association.
  /// Each row gains `tenantName` from the association directory (cached per page).
  @override
  Future<InvoicePage> invoices(
    String companyId,
    int page, {
    String? status,
    String? sourceType,
  }) async {
    final result = ResultPage.fromJson(
      await api.get(
        '$prefix/invoices',
        query: {
          ...scope(companyId),
          'page': page,
          'pageSize': 20,
          'status': ?status,
          'sourceType': ?sourceType,
        },
        authenticated: true,
      ),
      pageKey: 'pageNumber',
    );
    final names = <String, Future<String?>>{};
    Future<String?> name(String tenantId) => names.putIfAbsent(tenantId, () async {
      try {
        final identity = jsonObject(
          await api.get('/platform-tenant/api/associations/$tenantId/colors', authenticated: true),
        );
        final value = textOf(identity, 'displayName');
        return value.isEmpty ? null : value;
      } catch (_) {
        return null; // A missing association identity must not hide the invoice.
      }
    });
    final items = await Future.wait(
      result.items.map(
        (row) async => {
          ...row,
          'tenantName':
              (textOf(row, 'tenantId').isEmpty ? null : await name(textOf(row, 'tenantId'))) ??
              'Hiệp hội',
        },
      ),
    );
    return InvoicePage(items.map(invoiceFromJson).toList(), result.page, result.total);
  }

  /// Payer-visible amounts of one invoice.
  @override
  Future<InvoiceRecord> checkoutSummary(String companyId, String invoiceId) async =>
      invoiceFromJson(
        jsonObject(
          await api.get(
            '$prefix/invoices/${Uri.encodeComponent(invoiceId)}/checkout-summary',
            query: scope(companyId),
            authenticated: true,
          ),
        ),
      );

  /// Receipt issued automatically for the verified payment; 404 until it is issued.
  @override
  Future<PaymentReceipt> receipt(String companyId, String invoiceId) async =>
      paymentReceiptFromJson(
        jsonObject(
          await api.get(
            '$prefix/invoices/${Uri.encodeComponent(invoiceId)}/receipt',
            query: scope(companyId),
            authenticated: true,
          ),
        ),
      );

  /// Every checkout opened for the invoice, including cancelled or expired ones.
  @override
  Future<List<PaymentIntent>> paymentAttempts(String companyId, String invoiceId) async =>
      _intentRows(
        jsonRows(
          await api.get(
            '$prefix/invoices/${Uri.encodeComponent(invoiceId)}/payment-attempts',
            query: scope(companyId),
            authenticated: true,
          ),
        ),
      );
}

List<PaymentIntent> _intentRows(List<Json> rows) => rows.map(paymentIntentFromJson).toList();
