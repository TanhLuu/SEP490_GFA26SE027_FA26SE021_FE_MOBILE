part of 'payment_cubit.dart';

final class PaymentState {
  const PaymentState({
    this.member,
    this.paymentInvoiceId,
    this.paymentPending = false,
    this.pendingSubscriptionId,
    this.attempt,
    this.status,
    this.payUrl,
    this.attempts = const [],
    this.loading = false,
    this.busy = false,
    this.failure,
    this.purchase,
    this.package,
    this.notice,
    this.historyLoaded = false,
  });
  final MembershipRecord? member;
  final SavedPaymentAttempt? attempt;
  final PaymentStatus? status;
  final PackageSubscription? purchase;
  final PackageOffer? package;
  final String? paymentInvoiceId, pendingSubscriptionId;
  final bool paymentPending;
  final String? notice;
  final bool historyLoaded;
  final String? payUrl;
  final List<PaymentIntent> attempts;
  final bool loading, busy;
  final AppFailure? failure;
  bool get canLaunch =>
      paymentInvoiceId != null &&
      paymentPending &&
      attempt == null &&
      !busy &&
      !loading &&
      failure == null;

  String? get intentStatus => status?.intent.status;
  bool get _idle => !busy && !loading && failure == null;
  bool get hasUnsettledFunds =>
      (status?.intent.providerAmountPaid ?? 0) > 0 || (status?.invoice.paidAmount ?? 0) > 0;
  bool get canCheckout =>
      _idle && _payable && !hasUnsettledFunds && status?.invoice.status == 'ISSUED';
  bool get _payable =>
      paymentInvoiceId != null &&
      paymentPending &&
      !const ['PAID', 'VOID'].contains(status?.invoice.status);

  /// The saved attempt is still open: the server checks it with PayOS and hands back its link.
  bool get canResume =>
      _payable &&
      attempt?.paymentIntentId != null &&
      openIntentStatuses.contains(intentStatus) &&
      _idle;

  /// The saved attempt ended (cancelled, expired or failed) while the fee still waits: a new one may start.
  bool get canRestart =>
      _payable &&
      attempt?.paymentIntentId != null &&
      const ['FAILED', 'CANCELLED', 'EXPIRED'].contains(intentStatus) &&
      (status?.intent.providerAmountPaid ?? 0) == 0 &&
      _idle;
}
