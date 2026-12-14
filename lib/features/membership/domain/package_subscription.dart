class PackageSubscription {
  const PackageSubscription({
    this.status = '',
    this.promotionName = '',
    this.subscriptionId,
    this.packageVersionId,
    this.billingInvoiceId,
    this.clientRequestId,
    this.startsAt,
    this.endsAt,
    this.dueAt,
    this.replacedAt,
    this.operation,
    this.purchaseKind,
    this.discountAmount,
  });
  final String status, promotionName;
  final String? subscriptionId,
      packageVersionId,
      billingInvoiceId,
      clientRequestId,
      startsAt,
      endsAt,
      dueAt,
      replacedAt,
      operation,
      purchaseKind;
  final num? discountAmount;
  bool isScheduledAt(DateTime now) =>
      status == 'PAID' &&
      replacedAt == null &&
      DateTime.tryParse(startsAt ?? '')?.isAfter(now) == true;

  Map<String, Object?> displayDates() => {'startsAt': startsAt, 'endsAt': endsAt, 'dueAt': dueAt};
}
