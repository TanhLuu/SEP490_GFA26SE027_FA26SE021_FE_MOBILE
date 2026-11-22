import 'invoice_record.dart';
import 'payment_intent.dart';
import 'payment_status.dart';
export 'invoice_record.dart';
export 'payment_intent.dart';
export 'payment_status.dart';

abstract interface class PaymentAttemptStore {
  Future<SavedPaymentAttempt?> read(String accountId, String invoiceId);
  Future<void> write(String accountId, String invoiceId, SavedPaymentAttempt attempt);
  Future<void> remove(String accountId, String invoiceId);
}

abstract interface class PaymentRepository {
  PaymentAttemptStore get attempts;
  Future<PaymentLaunch> launch(String companyId, String invoiceId, String requestId);
  Future<PaymentStatus> status(String companyId, String id);
  Future<void> refresh(String companyId, String id);
  Future<InvoicePage> invoices(String companyId, int page, {String? status, String? sourceType});
  Future<InvoiceRecord> checkoutSummary(String companyId, String invoiceId);
  Future<PaymentReceipt> receipt(String companyId, String invoiceId);
  Future<List<PaymentIntent>> paymentAttempts(String companyId, String invoiceId);
}
