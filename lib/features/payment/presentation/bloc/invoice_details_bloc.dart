import '../../../../core/bloc/bloc_reply.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';

import '../../domain/payment_repository.dart';

export '../../../../core/bloc/bloc_reply.dart';

part 'invoice_details_event.dart';

final class InvoiceDetailsState {
  const InvoiceDetailsState({
    this.summary,
    this.attempts = const [],
    this.receipt,
    this.loading = false,
    this.failure,
    this.synchronizationFailure,
  });
  final InvoiceRecord? summary;
  final List<PaymentIntent> attempts;

  /// Internal receipt of the verified payment; null until it is issued.
  final PaymentReceipt? receipt;
  final bool loading;
  final AppFailure? failure, synchronizationFailure;
}

/// Payer-only invoice history. Provider returns never establish payment success.
class InvoiceDetailsBloc extends Bloc<InvoiceDetailsEvent, InvoiceDetailsState> {
  InvoiceDetailsBloc(this.repository, this.company, this.invoice)
    : super(const InvoiceDetailsState()) {
    on<InvoiceDetailsLoadRequested>((event, emit) => event.settle(() => _onLoad(event, emit)));
  }
  final PaymentRepository repository;
  final String company, invoice;
  AppFailure _failure(Object error) =>
      error is AppFailure ? error : const AppFailure(FailureCategory.unexpected);

  Future<void> _onLoad(InvoiceDetailsLoadRequested event, Emitter<InvoiceDetailsState> emit) async {
    if (state.loading) return;
    final old = state;
    emit(
      InvoiceDetailsState(
        summary: old.summary,
        attempts: old.attempts,
        receipt: old.receipt,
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
                  item.provider == 'PAYOS' &&
                  RegExp(r'^\d{1,16}$').hasMatch(item.providerReference ?? ''),
            )
            .map((item) async {
              try {
                await repository.refresh(company, item.paymentIntentId);
              } catch (error) {
                synchronizationFailure ??= _failure(error);
              }
            }),
      );
      final data = await Future.wait<Object>([
        repository.checkoutSummary(company, invoice),
        repository.paymentAttempts(company, invoice),
      ]);
      final attempts = data[1] as List<PaymentIntent>;
      final receipt = attempts.any((item) => item.status == 'SUCCEEDED')
          ? await repository
                .receipt(company, invoice)
                .then<PaymentReceipt?>((r) => r, onError: (_) => null)
          : null;
      if (isClosed) return;
      emit(
        InvoiceDetailsState(
          summary: data[0] as InvoiceRecord,
          attempts: attempts,
          receipt: receipt,
          synchronizationFailure: synchronizationFailure,
        ),
      );
    } catch (error) {
      if (!isClosed) {
        emit(
          InvoiceDetailsState(
            summary: old.summary,
            attempts: old.attempts,
            receipt: old.receipt,
            failure: _failure(error),
          ),
        );
      }
    }
  }
}
