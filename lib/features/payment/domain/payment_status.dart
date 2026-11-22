import 'invoice_record.dart';
import 'payment_intent.dart';

final class PaymentStatus {
  const PaymentStatus({this.invoice = const InvoiceRecord(), this.intent = const PaymentIntent()});
  final InvoiceRecord invoice;
  final PaymentIntent intent;
}

final class PaymentLaunch {
  const PaymentLaunch(this.intent, this.payUrl);
  final PaymentIntent intent;
  final String? payUrl;
}

final class SavedPaymentAttempt {
  const SavedPaymentAttempt({required this.clientRequestId, this.paymentIntentId});
  final String clientRequestId;
  final String? paymentIntentId;
}

final class PaymentReceipt {
  const PaymentReceipt({
    this.receiptNumber = '',
    this.issuedAt = '',
    this.paymentTransactionId = '',
  });
  final String receiptNumber, issuedAt, paymentTransactionId;
  Map<String, Object?> get displayValues => {
    'receiptNumber': receiptNumber,
    'issuedAt': issuedAt,
    'paymentTransactionId': paymentTransactionId,
  };
}
