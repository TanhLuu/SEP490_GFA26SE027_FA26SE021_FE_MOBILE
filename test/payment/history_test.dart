import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/network/json_readers.dart';
import 'package:bizconnect_mobile/features/payment/presentation/bloc/invoice_history_cubit.dart';
import '../support/fakes.dart';

class FakeInvoiceHistory extends FakePayments {
  final queries = <({int page, String? status, String? sourceType})>[];
  bool fail = false;
  @override
  Future<ResultPage> invoices(
    String companyId,
    int page, {
    String? status,
    String? sourceType,
  }) async {
    queries.add((page: page, status: status, sourceType: sourceType));
    if (fail) throw const AppFailure(FailureCategory.network);
    return ResultPage(
      [
        {'invoiceId': 'invoice-$page'},
      ],
      page,
      40,
    );
  }
}

void main() {
  late FakeInvoiceHistory repository;
  late InvoiceHistoryCubit cubit;
  setUp(() {
    repository = FakeInvoiceHistory();
    cubit = InvoiceHistoryCubit(repository, 'company-a');
  });
  tearDown(() => cubit.close());
  test('MOB-INVOICE-001 [N] status and source filters restart from first page', () async {
    await cubit.load();
    await cubit.load(more: true);
    await cubit.filter(status: 'ISSUED', sourceType: 'MEMBERSHIP_FEE');
    expect(repository.queries.last, (page: 1, status: 'ISSUED', sourceType: 'MEMBERSHIP_FEE'));
    expect(cubit.state.items, hasLength(1));
  });
  test('MOB-INVOICE-002 [N] clearing filters omits status and type from request', () async {
    await cubit.filter(status: 'PAID', sourceType: 'EVENT_FEE');
    await cubit.filter(status: '', sourceType: '');
    expect(repository.queries.last, (page: 1, status: null, sourceType: null));
  });
  test('MOB-INVOICE-003 [A] failed next page retains already loaded invoices', () async {
    await cubit.load();
    repository.fail = true;
    await cubit.load(more: true);
    expect(cubit.state.items.single['invoiceId'], 'invoice-1');
    expect(cubit.state.failure!.category, FailureCategory.network);
    expect(cubit.state.loading, isFalse);
  });
}
