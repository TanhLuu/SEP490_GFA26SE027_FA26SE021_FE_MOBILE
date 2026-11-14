import '../../../../core/bloc/bloc_reply.dart';

export '../../../../core/bloc/bloc_reply.dart';
export 'payment_bloc_helpers.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bizconnect_mobile/core/network/request_id.dart';
import '../../../../core/error/app_failure.dart';

import '../../../membership/domain/package_offer.dart';
import '../../../membership/domain/package_subscription.dart';
import '../../../membership/domain/membership_repository.dart';
import '../../domain/payment_repository.dart';
import '../membership_checkout_request.dart';
import 'payment_bloc_helpers.dart';

part 'payment_event.dart';

part 'payment_state.dart';
part 'payment_snapshot.dart';

class PaymentBloc extends Bloc<PaymentEvent, PaymentState> {
  PaymentBloc(this.repository, this.memberships, this.accountId, this.companyId, this.membershipId)
    : super(const PaymentState()) {
    on<PaymentCheckoutRequested>(_onCheckout);
    on<PaymentLoadHistoryRequested>(_onLoadHistory);
    on<PaymentLoadRequested>((event, emit) => event.settle(() => _onLoad(event, emit)));
    on<PaymentLaunchRequested>(_onLaunch);
    on<PaymentResumeRequested>(_onResume);
    on<PaymentRestartRequested>(_onRestart);
    on<PaymentSynchronizeRequested>(_onSynchronize);
    on<PaymentCancelPendingPurchaseRequested>(
      (event, emit) => event.settle(() => _onCancelPendingPurchase(event, emit)),
    );
    on<PaymentRefreshRequested>(_onRefresh);
  }
  final PaymentRepository repository;
  final MembershipRepository memberships;
  final String accountId, companyId, membershipId;

  Future<void> _onCheckout(PaymentCheckoutRequested event, Emitter<PaymentState> emit) {
    final PaymentCheckoutRequested(:expected) = event;
    return event.settle(() async {
      if (!state.canCheckout) return null;
      if (expected != null &&
          (state.paymentInvoiceId != expected.invoiceId ||
              state.purchase?.subscriptionId != expected.subscriptionId)) {
        emit(
          _copy(
            failure: const AppFailure(FailureCategory.conflict, code: 'PAYMENT_SOURCE_CHANGED'),
          ),
        );
        return null;
      }
      final invoice = state.status?.invoice ?? const InvoiceRecord();
      if (expected?.expectedAmount != null && invoice.totalAmount != expected!.expectedAmount) {
        emit(
          _copy(
            failure: const AppFailure(FailureCategory.conflict, code: 'PAYMENT_AMOUNT_CHANGED'),
          ),
        );
        return null;
      }
      if (state.canRestart) return _restart(emit);
      if (state.canResume) return _resume(emit);
      return _launch(emit, recover: state.attempt != null);
    });
  }

  Future<void> _onLoadHistory(PaymentLoadHistoryRequested event, Emitter<PaymentState> emit) async {
    final invoiceId = state.paymentInvoiceId;
    if (invoiceId is! String || state.busy || state.loading) return;
    emit(_copy(busy: true));
    try {
      final attempts = await repository.paymentAttempts(companyId, invoiceId);
      if (!isClosed) {
        emit(
          PaymentState(
            member: state.member,
            paymentInvoiceId: state.paymentInvoiceId,
            paymentPending: state.paymentPending,
            pendingSubscriptionId: state.pendingSubscriptionId,
            purchase: state.purchase,
            package: state.package,
            attempt: state.attempt,
            status: state.status,
            payUrl: state.payUrl,
            notice: state.notice,
            attempts: attempts,
            historyLoaded: true,
          ),
        );
      }
    } catch (e) {
      if (!isClosed) emit(_copy(failure: _asFailure(e)));
    }
  }

  Future<void> _onLoad(PaymentLoadRequested event, Emitter<PaymentState> emit) async {
    if (state.loading || state.busy) return;
    emit(_copy(loading: true));
    try {
      final next = await _snapshot(payUrl: state.payUrl);
      if (!isClosed) emit(next);
    } catch (error) {
      if (!isClosed) emit(_copy(failure: _asFailure(error)));
    }
  }

  AppFailure _asFailure(Object error) =>
      error is AppFailure ? error : const AppFailure(FailureCategory.unexpected);
  PaymentState _copy({
    bool busy = false,
    bool loading = false,
    AppFailure? failure,
    SavedPaymentAttempt? attempt,
  }) => PaymentState(
    purchase: state.purchase,
    package: state.package,
    notice: state.notice,
    historyLoaded: state.historyLoaded,
    member: state.member,
    paymentInvoiceId: state.paymentInvoiceId,
    paymentPending: state.paymentPending,
    pendingSubscriptionId: state.pendingSubscriptionId,
    attempt: attempt ?? state.attempt,
    status: state.status,
    payUrl: state.payUrl,
    attempts: state.attempts,
    busy: busy,
    loading: loading,
    failure: failure,
  );
  Future<void> _onLaunch(PaymentLaunchRequested event, Emitter<PaymentState> emit) =>
      event.settle(() => _launch(emit, recover: event.recover));

  Future<String?> _launch(Emitter<PaymentState> emit, {required bool recover}) async {
    if (state.busy ||
        state.loading ||
        state.paymentInvoiceId == null ||
        !state.paymentPending ||
        (!recover && !state.canLaunch)) {
      return null;
    }
    final invoiceId = state.paymentInvoiceId!;
    emit(_copy(busy: true));
    try {
      final known = await repository.attempts.read(accountId, invoiceId);
      if (recover && known == null) {
        if (!isClosed) emit(_copy());
        return null;
      }
      return await _start(
        emit,
        invoiceId,
        known ?? SavedPaymentAttempt(clientRequestId: newClientRequestId()),
      );
    } catch (error) {
      if (!isClosed) emit(_copy(failure: _asFailure(error)));
      return null;
    }
  }

  Future<void> _onResume(PaymentResumeRequested event, Emitter<PaymentState> emit) =>
      event.settle(() => _resume(emit));

  Future<String?> _resume(Emitter<PaymentState> emit) async {
    if (!state.canResume) return null;
    final invoiceId = state.paymentInvoiceId!;
    emit(_copy(busy: true));
    try {
      return await _start(emit, invoiceId, state.attempt!);
    } catch (error) {
      if (!isClosed) emit(_copy(failure: _asFailure(error)));
      return null;
    }
  }

  Future<void> _onRestart(PaymentRestartRequested event, Emitter<PaymentState> emit) =>
      event.settle(() => _restart(emit));

  Future<String?> _restart(Emitter<PaymentState> emit) async {
    if (!state.canRestart) return null;
    final invoiceId = state.paymentInvoiceId!;
    emit(_copy(busy: true));
    try {
      return await _start(
        emit,
        invoiceId,
        SavedPaymentAttempt(clientRequestId: newClientRequestId()),
      );
    } catch (error) {
      if (!isClosed) emit(_copy(failure: _asFailure(error)));
      return null;
    }
  }

  Future<String?> _start(
    Emitter<PaymentState> emit,
    String invoiceId,
    SavedPaymentAttempt attempt,
  ) async {
    // Persist BEFORE POST. A lost response must be recovered with this exact key.
    await repository.attempts.write(accountId, invoiceId, attempt);
    if (!isClosed) emit(_copy(busy: true, attempt: attempt));
    final result = await repository.launch(companyId, invoiceId, attempt.clientRequestId);
    final intent = result.intent;
    final saved = SavedPaymentAttempt(
      paymentIntentId: intent.paymentIntentId,
      clientRequestId: intent.clientRequestId ?? attempt.clientRequestId,
    );
    await repository.attempts.write(accountId, invoiceId, saved);
    final payUrl = result.payUrl;
    final open = openIntentStatuses.contains(intent.status);
    final invoice = await repository.checkoutSummary(companyId, invoiceId);
    final valid =
        open &&
        invoice.status == 'ISSUED' &&
        (invoice.paidAmount ?? 0) == 0 &&
        (intent.providerAmountPaid ?? 0) == 0;
    if (!isClosed) {
      emit(
        PaymentState(
          member: state.member,
          paymentInvoiceId: state.paymentInvoiceId,
          paymentPending: state.paymentPending,
          pendingSubscriptionId: state.pendingSubscriptionId,
          purchase: state.purchase,
          package: state.package,
          attempt: saved,
          status: PaymentStatus(invoice: invoice, intent: intent),
          payUrl: valid ? payUrl : null,
        ),
      );
    }
    if (!valid) {
      await _onLoad(PaymentLoadRequested(), emit);
      return null;
    }
    final uri = payUrl == null ? null : Uri.tryParse(payUrl);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.userInfo.isNotEmpty ||
        !(uri.host == 'payos.vn' || uri.host.endsWith('.payos.vn'))) {
      throw const AppFailure(FailureCategory.validation, code: 'PAYMENT_LINK_INVALID');
    }
    return payUrl;
  }

  Future<void> _onSynchronize(PaymentSynchronizeRequested event, Emitter<PaymentState> emit) =>
      state.attempt?.paymentIntentId != null
      ? _onRefresh(const PaymentRefreshRequested(), emit)
      : _onLoad(PaymentLoadRequested(), emit);

  Future<void> _onCancelPendingPurchase(
    PaymentCancelPendingPurchaseRequested event,
    Emitter<PaymentState> emit,
  ) async {
    final purchase = state.pendingSubscriptionId;
    if (purchase is! String || state.busy || state.loading) return;
    emit(_copy(busy: true));
    try {
      await memberships.cancelPackage(companyId, membershipId, purchase);
      final invoiceId = state.paymentInvoiceId;
      if (invoiceId is String) await repository.attempts.remove(accountId, invoiceId);
      final next = await _snapshot();
      if (!isClosed) {
        emit(
          PaymentState(
            member: next.member,
            paymentInvoiceId: next.paymentInvoiceId,
            paymentPending: next.paymentPending,
            pendingSubscriptionId: next.pendingSubscriptionId,
            purchase: next.purchase,
            package: next.package,
            status: next.status,
            notice: 'Đã hủy yêu cầu chưa thanh toán. Gói đang sử dụng được giữ nguyên.',
          ),
        );
      }
    } catch (error) {
      if (!isClosed) emit(_copy(failure: _asFailure(error)));
    }
  }

  Future<void> _onRefresh(PaymentRefreshRequested event, Emitter<PaymentState> emit) async {
    if (state.busy || state.loading || state.attempt?.paymentIntentId == null) return;
    emit(_copy(busy: true));
    try {
      await repository.refresh(companyId, state.attempt!.paymentIntentId!);
      final next = await _snapshot();
      if (!isClosed) emit(next);
    } catch (error) {
      if (!isClosed) emit(_copy(failure: _asFailure(error)));
    }
  }
}
