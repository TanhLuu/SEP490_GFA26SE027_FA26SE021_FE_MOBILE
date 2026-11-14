import '../../../../core/bloc/bloc_reply.dart';

export '../../../../core/bloc/bloc_reply.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bizconnect_mobile/core/network/request_id.dart';

import '../../../../core/error/app_failure.dart';

import '../../domain/payment_repository.dart';

part 'invoice_checkout_event.dart';

final class InvoiceCheckoutState {
  const InvoiceCheckoutState({this.busy = false, this.failure, this.refreshInvoice = false});
  final bool busy;
  final AppFailure? failure;
  final bool refreshInvoice;
}

/// Checkout from invoice history, shared by membership and event fees.
class InvoiceCheckoutBloc extends Bloc<InvoiceCheckoutEvent, InvoiceCheckoutState> {
  InvoiceCheckoutBloc(this.repository, this.accountId, this.companyId, this.invoiceId)
    : super(const InvoiceCheckoutState()) {
    on<InvoiceCheckoutResumeRequested>(_onResume);
    on<InvoiceCheckoutSynchronizeRequested>(_onSynchronize);
  }
  final PaymentRepository repository;
  final String accountId, companyId, invoiceId;

  static bool _collected(PaymentIntent intent) => (intent.providerAmountPaid ?? 0) > 0;
  static bool _finished(PaymentIntent intent) =>
      intent.status == 'SUCCEEDED' ||
      (const ['FAILED', 'CANCELLED', 'EXPIRED'].contains(intent.status) && !_collected(intent));

  Future<void> _onResume(
    InvoiceCheckoutResumeRequested event,
    Emitter<InvoiceCheckoutState> emit,
  ) => event.settle(() async {
    if (isClosed || state.busy) return null;
    emit(const InvoiceCheckoutState(busy: true));
    try {
      final summary = await repository.checkoutSummary(companyId, invoiceId);
      if (isClosed) return null;
      if (summary.status != 'ISSUED' || (summary.remainingAmount ?? 0) <= 0) {
        if (const ['PAID', 'VOID'].contains(summary.status)) {
          await repository.attempts.remove(accountId, invoiceId);
        }
        if (!isClosed) emit(const InvoiceCheckoutState(refreshInvoice: true));
        return null;
      }
      if ((summary.paidAmount ?? 0) > 0) throw _reconciliation;
      final attempt =
          await repository.attempts.read(accountId, invoiceId) ??
          SavedPaymentAttempt(clientRequestId: newClientRequestId());
      // Persist before POST; interrupted requests and a reopened screen reuse the same reservation.
      await repository.attempts.write(accountId, invoiceId, attempt);
      if (isClosed) return null;
      final result = await repository.launch(companyId, invoiceId, attempt.clientRequestId);
      final intent = result.intent;
      await repository.attempts.write(
        accountId,
        invoiceId,
        SavedPaymentAttempt(
          clientRequestId: intent.clientRequestId ?? attempt.clientRequestId,
          paymentIntentId: intent.paymentIntentId,
        ),
      );
      if (_finished(intent)) {
        await repository.attempts.remove(accountId, invoiceId);
        if (!isClosed) emit(const InvoiceCheckoutState(refreshInvoice: true));
        return null;
      }
      if (_collected(intent)) throw _reconciliation;
      final url = Uri.tryParse(result.payUrl ?? '');
      if (!const ['CREATED', 'PENDING'].contains(intent.status) ||
          url == null ||
          url.scheme != 'https' ||
          url.userInfo.isNotEmpty ||
          !(url.host == 'payos.vn' || url.host.endsWith('.payos.vn'))) {
        throw const AppFailure(FailureCategory.server, code: 'PAYOS_PAYMENT_URL_INVALID');
      }
      if (isClosed) return null;
      emit(const InvoiceCheckoutState());
      return url.toString();
    } catch (error) {
      _fail(emit, error);
      return null;
    }
  });

  Future<void> _onSynchronize(
    InvoiceCheckoutSynchronizeRequested event,
    Emitter<InvoiceCheckoutState> emit,
  ) async {
    if (isClosed || state.busy) return;
    emit(const InvoiceCheckoutState(busy: true));
    try {
      final saved = await repository.attempts.read(accountId, invoiceId);
      final intentId = saved?.paymentIntentId;
      if (intentId != null) {
        await repository.refresh(companyId, intentId);
        final status = await repository.status(companyId, intentId);
        if (_finished(status.intent) || const ['PAID', 'VOID'].contains(status.invoice.status)) {
          await repository.attempts.remove(accountId, invoiceId);
        }
      }
      if (!isClosed) emit(const InvoiceCheckoutState(refreshInvoice: true));
    } catch (error) {
      _fail(emit, error);
    }
  }

  static const _reconciliation = AppFailure(
    FailureCategory.conflict,
    code: 'PAYMENT_REQUIRES_RECONCILIATION',
  );
  void _fail(Emitter<InvoiceCheckoutState> emit, Object error) {
    if (!isClosed) {
      emit(
        InvoiceCheckoutState(
          failure: error is AppFailure ? error : const AppFailure(FailureCategory.unexpected),
        ),
      );
    }
  }
}
