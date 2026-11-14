final class PaymentIntent {
  const PaymentIntent({
    this.paymentIntentId = '',
    this.status,
    this.clientRequestId,
    this.provider,
    this.providerReference,
    this.createdAt,
    this.paidAt,
    this.expiresAt,
    this.providerSyncedAt,
    this.amount,
    this.providerAmountPaid,
    this.providerDetails = const ProviderPaymentDetails(),
    this.hasValues = false,
  });
  final String paymentIntentId;
  final String? status,
      clientRequestId,
      provider,
      providerReference,
      createdAt,
      paidAt,
      expiresAt,
      providerSyncedAt;
  final num? amount, providerAmountPaid;
  final ProviderPaymentDetails providerDetails;
  final bool hasValues;
  Map<String, Object?> get displayValues => {
    'createdAt': createdAt,
    'paidAt': paidAt,
    'amount': amount,
    'status': status,
  };
}

final class ProviderPaymentDetails {
  const ProviderPaymentDetails({
    this.paymentLinkId,
    this.description,
    this.createdAt,
    this.cancelledAt,
    this.transactions = const [],
  });
  final String? paymentLinkId, description, createdAt, cancelledAt;
  final List<PaymentTransfer> transactions;
}

final class PaymentTransfer {
  const PaymentTransfer({this.reference, this.amount, this.occurredAt});
  final String? reference, occurredAt;
  final num? amount;
}
