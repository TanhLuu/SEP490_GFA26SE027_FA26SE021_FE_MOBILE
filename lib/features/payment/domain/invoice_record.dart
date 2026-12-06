final class InvoiceRecord {
  const InvoiceRecord({
    this.invoiceId = '',
    this.tenantId = '',
    this.invoiceNumber,
    this.status = '',
    this.sourceType = '',
    this.tenantName = '',
    this.totalAmount,
    this.remainingAmount,
    this.paidAmount,
    this.discountAmount,
    this.discountDescription,
    this.dueAt,
    this.issuedAt,
    this.paidAt,
    this.refundedOn,
    this.refundNote,
  });
  final String invoiceId, tenantId, status, sourceType, tenantName;
  final String? invoiceNumber, discountDescription, dueAt, issuedAt, paidAt;

  /// The association recorded (yyyy-MM-dd) that it paid this event fee back outside BizConnect.
  final String? refundedOn, refundNote;
  final num? totalAmount, remainingAmount, paidAmount, discountAmount;
  Map<String, Object?> get displayValues => {
    'invoiceNumber': invoiceNumber,
    'status': status,
    'totalAmount': totalAmount,
    'remainingAmount': remainingAmount,
    'paidAmount': paidAmount,
    'discountAmount': discountAmount,
    'discountDescription': discountDescription,
    'dueAt': dueAt,
  };
}

final class InvoicePage {
  const InvoicePage(this.items, this.page, this.total);
  final List<InvoiceRecord> items;
  final int page, total;
}
