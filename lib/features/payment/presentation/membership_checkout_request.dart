/// Created only after an explicit checkout tap; a plain deep link never starts a payment.
class MembershipCheckoutRequest {
  const MembershipCheckoutRequest({
    required this.subscriptionId,
    required this.invoiceId,
    this.expectedAmount,
  });
  final String subscriptionId, invoiceId;
  final num? expectedAmount;
}
