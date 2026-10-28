import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../data/payment_repository.dart';

final class InvoiceDetailsState {
  const InvoiceDetailsState({
    this.summary,
    this.transactions = const [],
    this.receipts = const [],
    this.attempts = const [],
    this.page = 0,
    this.total = 0,
    this.loading = false,
    this.loadingMore = false,
    this.failure,
    this.synchronizationFailure,
  });
  final Json? summary;
  final List<Json> transactions, receipts, attempts;
  final int page, total;
  final bool loading, loadingMore;
  final AppFailure? failure, synchronizationFailure;
  bool get hasMore => transactions.length < total;
}

/// Payer-only invoice history. Provider returns never establish payment success.
class InvoiceDetailsCubit extends Cubit<InvoiceDetailsState> {
  InvoiceDetailsCubit(this.repository, this.company, this.invoice)
    : super(const InvoiceDetailsState());
  final PaymentRepository repository;
  final String company, invoice;
  AppFailure _failure(Object error) =>
      error is AppFailure ? error : const AppFailure(FailureCategory.unexpected);

  Future<void> load() async {
    if (state.loading || state.loadingMore) return;
    final old = state;
    emit(
      InvoiceDetailsState(
        summary: old.summary,
        transactions: old.transactions,
        receipts: old.receipts,
        attempts: old.attempts,
        page: old.page,
        total: old.total,
        loading: true,
      ),
    );
    try {
      final known = await repository.paymentAttempts(company, invoice);
      AppFailure? synchronizationFailure;
      await Future.wait(
        known
            .where(
              (item) =>
                  item['provider'] == 'PAYOS' &&
                  RegExp(r'^\d{1,16}$').hasMatch(textOf(item, 'providerReference')),
            )
            .map((item) async {
              try {
                await repository.refresh(company, textOf(item, 'paymentIntentId'));
              } catch (error) {
                synchronizationFailure ??= _failure(error);
              }
            }),
      );
      final data = await Future.wait<Object>([
        repository.checkoutSummary(company, invoice),
        repository.transactions(company, invoice, 1),
        repository.receipts(company, invoice),
        repository.paymentAttempts(company, invoice),
      ]);
      if (isClosed) return;
      final transactions = data[1] as ResultPage;
      emit(
        InvoiceDetailsState(
          summary: data[0] as Json,
          transactions: transactions.items,
          receipts: data[2] as List<Json>,
          attempts: data[3] as List<Json>,
          page: transactions.page,
          total: transactions.total,
          synchronizationFailure: synchronizationFailure,
        ),
      );
    } catch (error) {
      if (!isClosed) {
        emit(
          InvoiceDetailsState(
            summary: old.summary,
            transactions: old.transactions,
            receipts: old.receipts,
            attempts: old.attempts,
            page: old.page,
            total: old.total,
            failure: _failure(error),
          ),
        );
      }
    }
  }

  Future<void> more() async {
    final old = state;
    if (old.loading || old.loadingMore || !old.hasMore) return;
    emit(
      InvoiceDetailsState(
        summary: old.summary,
        transactions: old.transactions,
        receipts: old.receipts,
        attempts: old.attempts,
        page: old.page,
        total: old.total,
        loadingMore: true,
        synchronizationFailure: old.synchronizationFailure,
      ),
    );
    try {
      final result = await repository.transactions(company, invoice, old.page + 1);
      if (isClosed) return;
      emit(
        InvoiceDetailsState(
          summary: old.summary,
          transactions: [...old.transactions, ...result.items],
          receipts: old.receipts,
          attempts: old.attempts,
          page: result.page,
          total: result.total,
          synchronizationFailure: old.synchronizationFailure,
        ),
      );
    } catch (error) {
      if (!isClosed) {
        emit(
          InvoiceDetailsState(
            summary: old.summary,
            transactions: old.transactions,
            receipts: old.receipts,
            attempts: old.attempts,
            page: old.page,
            total: old.total,
            synchronizationFailure: old.synchronizationFailure,
            failure: _failure(error),
          ),
        );
      }
    }
  }
}
