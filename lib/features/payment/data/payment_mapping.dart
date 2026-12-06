import '../../../core/network/json_readers.dart';
import '../domain/payment_repository.dart';

InvoiceRecord invoiceFromJson(Json row) => InvoiceRecord(
  invoiceId: textOf(row, 'invoiceId'),
  tenantId: textOf(row, 'tenantId'),
  invoiceNumber: row['invoiceNumber'] as String?,
  status: textOf(row, 'status'),
  sourceType: textOf(row, 'sourceType'),
  tenantName: textOf(row, 'tenantName'),
  totalAmount: row['totalAmount'] as num?,
  remainingAmount: row['remainingAmount'] as num?,
  paidAmount: row['paidAmount'] as num?,
  discountAmount: row['discountAmount'] as num?,
  discountDescription: row['discountDescription'] as String?,
  dueAt: row['dueAt'] as String?,
  issuedAt: row['issuedAt'] as String?,
  paidAt: row['paidAt'] as String?,
  refundedOn: _refund(row)?['refundedOn'] as String?,
  refundNote: _refund(row)?['note'] as String?,
);

/// The association's external refund statement (`externalRefund`), absent for most invoices.
Json? _refund(Json row) => row['externalRefund'] is Map ? jsonObject(row['externalRefund']) : null;
PaymentIntent paymentIntentFromJson(Json row) {
  final details = jsonObject(row['providerDetails'] ?? {});
  return PaymentIntent(
    paymentIntentId: textOf(row, 'paymentIntentId'),
    status: row['status'] as String?,
    clientRequestId: row['clientRequestId'] as String?,
    provider: row['provider'] as String?,
    providerReference: row['providerReference']?.toString(),
    createdAt: row['createdAt'] as String?,
    paidAt: row['paidAt'] as String?,
    expiresAt: row['expiresAt'] as String?,
    providerSyncedAt: row['providerSyncedAt'] as String?,
    amount: row['amount'] as num?,
    providerAmountPaid: row['providerAmountPaid'] as num?,
    hasValues: row.isNotEmpty,
    providerDetails: ProviderPaymentDetails(
      paymentLinkId: details['paymentLinkId']?.toString(),
      description: details['description']?.toString(),
      createdAt: details['createdAt']?.toString(),
      cancelledAt: details['cancelledAt']?.toString(),
      transactions: [
        for (final t in jsonRows(details['transactions'] ?? []))
          PaymentTransfer(
            reference: t['reference']?.toString(),
            amount: t['amount'] as num?,
            occurredAt: t['occurredAt']?.toString(),
          ),
      ],
    ),
  );
}

PaymentStatus paymentStatusFromJson(Json row) => PaymentStatus(
  invoice: invoiceFromJson(jsonObject(row['invoice'] ?? {})),
  intent: paymentIntentFromJson(jsonObject(row['intent'] ?? {})),
);
PaymentLaunch paymentLaunchFromJson(Json row) =>
    PaymentLaunch(paymentIntentFromJson(jsonObject(row['intent'])), row['payUrl'] as String?);
SavedPaymentAttempt savedAttemptFromJson(Json row) => SavedPaymentAttempt(
  clientRequestId: row['clientRequestId'] as String,
  paymentIntentId: row['paymentIntentId'] as String?,
);
Json savedAttemptToJson(SavedPaymentAttempt value) => {
  'clientRequestId': value.clientRequestId,
  if (value.paymentIntentId != null) 'paymentIntentId': value.paymentIntentId,
};
PaymentReceipt paymentReceiptFromJson(Json row) => PaymentReceipt(
  receiptNumber: textOf(row, 'receiptNumber'),
  issuedAt: textOf(row, 'issuedAt'),
  paymentTransactionId: textOf(row, 'paymentTransactionId'),
);
