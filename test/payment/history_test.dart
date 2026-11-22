import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/payment/domain/payment_repository.dart';
import 'package:bizconnect_mobile/features/payment/presentation/bloc/invoice_history_bloc.dart';
import '../support/fakes.dart';

class FakeInvoiceHistory extends FakePayments {
  final queries = <({int page, String? status, String? sourceType})>[];
  bool fail = false;
  @override
  Future<InvoicePage> invoices(
    String companyId,
    int page, {
    String? status,
    String? sourceType,
  }) async {
    queries.add((page: page, status: status, sourceType: sourceType));
    if (fail) throw const AppFailure(FailureCategory.network);
    return InvoicePage([InvoiceRecord(invoiceId: 'invoice-$page')], page, 40);
  }
}

void main() {
  late FakeInvoiceHistory repository;
  late InvoiceHistoryBloc bloc;
  setUp(() {
    repository = FakeInvoiceHistory();
    bloc = InvoiceHistoryBloc(repository, 'company-a');
  });
  tearDown(() => bloc.close());
  test('MOB-INVOICE-001 [N] status and source filters restart from first page', () async {
    bloc.add(InvoiceHistoryLoadRequested());
    await pumpEventQueue();
    bloc.add(InvoiceHistoryLoadRequested(more: true));
    await pumpEventQueue();
    bloc.add(const InvoiceHistoryFilterRequested(status: 'ISSUED', sourceType: 'MEMBERSHIP_FEE'));
    await pumpEventQueue();
    expect(repository.queries.last, (page: 1, status: 'ISSUED', sourceType: 'MEMBERSHIP_FEE'));
    expect(bloc.state.items, hasLength(1));
  });
  test('MOB-INVOICE-002 [N] clearing filters omits status and type from request', () async {
    bloc.add(const InvoiceHistoryFilterRequested(status: 'PAID', sourceType: 'EVENT_FEE'));
    await pumpEventQueue();
    bloc.add(const InvoiceHistoryFilterRequested(status: '', sourceType: ''));
    await pumpEventQueue();
    expect(repository.queries.last, (page: 1, status: null, sourceType: null));
  });
  test('MOB-INVOICE-003 [A] failed next page retains already loaded invoices', () async {
    bloc.add(InvoiceHistoryLoadRequested());
    await pumpEventQueue();
    repository.fail = true;
    bloc.add(InvoiceHistoryLoadRequested(more: true));
    await pumpEventQueue();
    expect(bloc.state.items.single.invoiceId, 'invoice-1');
    expect(bloc.state.failure!.category, FailureCategory.network);
    expect(bloc.state.loading, isFalse);
  });
}
