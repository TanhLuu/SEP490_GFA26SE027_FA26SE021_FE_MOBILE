import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/core/network/request_cancellation.dart';
import 'package:bizconnect_mobile/features/payment/data/payment_repository.dart';

class _Attempts implements PaymentAttemptStore {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Api extends ApiClient {
  _Api() : super(baseUrl: 'https://unused.invalid');
  final started = Completer<void>();
  final names = <String, Completer<dynamic>>{};
  int nameCalls = 0;
  @override
  Future<dynamic> get(
    String path, {
    Map<String, Object?>? query,
    bool authenticated = false,
    RequestCancellation? cancellation,
  }) async {
    if (path.endsWith('/invoices')) {
      return {
        'items': [
          {'invoiceId': 'first', 'tenantId': 'a'},
          {'invoiceId': 'second', 'tenantId': 'b'},
          {'invoiceId': 'third', 'tenantId': 'a'},
        ],
        'pageNumber': 1,
        'total': 3,
      };
    }
    final tenant = path.split('/')[4];
    nameCalls++;
    final value = names.putIfAbsent(tenant, Completer<dynamic>.new);
    if (names.length == 2 && !started.isCompleted) started.complete();
    return value.future;
  }
}

void main() {
  test(
    'invoice names start in parallel, deduplicate tenants, and retain row order/fallback',
    () async {
      final api = _Api();
      final result = ApiPaymentRepository(api, _Attempts()).invoices('company', 1);
      await api.started.future.timeout(const Duration(seconds: 1));
      expect(api.nameCalls, 2);
      api.names['b']!.completeError(StateError('Identity unavailable'));
      api.names['a']!.complete({'displayName': 'Association A'});
      final page = await result;
      expect(page.items.map((row) => row.invoiceId), ['first', 'second', 'third']);
      expect(page.items.map((row) => row.tenantName), [
        'Association A',
        'Hiệp hội',
        'Association A',
      ]);
    },
  );
}
