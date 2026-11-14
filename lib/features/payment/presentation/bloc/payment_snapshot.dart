part of 'payment_cubit.dart';

extension _PaymentCubitRequests on PaymentCubit {
  Future<PaymentState> _snapshot({String? payUrl, bool reconcile = true, String? notice}) async {
    final member = await memberships.readMembership(companyId, membershipId);
    final terms = await memberships.subscriptions(companyId, membershipId);
    final pending = terms.where((r) => r.subscription.status == 'PENDING').firstOrNull;
    final purchase = pending?.subscription;
    final package = pending?.packageVersion;
    final linked = terms.any((r) => r.subscription.billingInvoiceId == member.billingInvoiceId);
    final invoiceId =
        purchase?.billingInvoiceId ??
        (member.status == 'PENDING_FEE' && !linked ? member.billingInvoiceId : null);
    final pendingSubscriptionId = purchase?.subscriptionId;
    var paymentPending = invoiceId != null;
    if (invoiceId == null) {
      return PaymentState(
        member: member,
        paymentInvoiceId: invoiceId,
        paymentPending: paymentPending,
        pendingSubscriptionId: pendingSubscriptionId,
        purchase: purchase,
        package: package,
        notice: notice ?? state.notice,
      );
    }
    final attempt = await repository.attempts.read(accountId, invoiceId);
    final intentId = attempt?.paymentIntentId;
    final result = intentId == null ? null : await repository.status(companyId, intentId);
    final invoice = result == null
        ? await repository.checkoutSummary(companyId, invoiceId)
        : result.invoice;
    final intent = result?.intent ?? const PaymentIntent();
    final terminal = const ['FAILED', 'CANCELLED', 'EXPIRED'].contains(intent.status);
    if (terminal && (intent.providerAmountPaid ?? 0) == 0) {
      await repository.attempts.remove(accountId, invoiceId);
    }
    if (reconcile &&
        const ['PAID', 'VOID'].contains(invoice.status) &&
        purchase?.subscriptionId != null) {
      await memberships.reconcilePackage(companyId, membershipId, purchase!.subscriptionId!);
      return _snapshot(
        reconcile: false,
        notice: invoice.status == 'PAID'
            ? 'Đã xác nhận thanh toán. Kỳ gói được cập nhật theo thời gian đã đăng ký.'
            : 'Yêu cầu thanh toán đã được hủy. Gói đang sử dụng được giữ nguyên.',
      );
    }
    if (const ['PAID', 'VOID'].contains(invoice.status)) paymentPending = false;
    return PaymentState(
      member: member,
      paymentInvoiceId: invoiceId,
      paymentPending: paymentPending,
      pendingSubscriptionId: pendingSubscriptionId,
      purchase: purchase,
      package: package,
      attempt: attempt,
      notice: notice,
      status: PaymentStatus(invoice: invoice, intent: intent),
      payUrl: terminal || !paymentPending ? null : payUrl,
    );
  }
}
