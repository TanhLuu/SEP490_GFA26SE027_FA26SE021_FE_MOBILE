part of 'invoice_checkout_bloc.dart';

sealed class InvoiceCheckoutEvent {
  const InvoiceCheckoutEvent();
}

final class InvoiceCheckoutResumeRequested extends InvoiceCheckoutEvent with Reply<String?> {
  InvoiceCheckoutResumeRequested();
}

/// Returning from the browser is navigation only: Billing verifies the payment with PayOS.
final class InvoiceCheckoutSynchronizeRequested extends InvoiceCheckoutEvent {
  const InvoiceCheckoutSynchronizeRequested();
}
