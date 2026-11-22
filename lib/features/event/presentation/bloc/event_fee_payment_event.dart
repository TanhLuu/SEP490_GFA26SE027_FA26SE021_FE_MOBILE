part of 'event_fee_payment_bloc.dart';

sealed class EventFeePaymentEvent {
  const EventFeePaymentEvent();
}

final class EventFeePaymentStartRequested extends EventFeePaymentEvent {
  const EventFeePaymentStartRequested();
}

/// Creates (or recovers, with the same request id) the payment intent and exposes its checkout URL.
final class EventFeePaymentPayRequested extends EventFeePaymentEvent with Reply<void> {
  EventFeePaymentPayRequested();
}

/// Asks Billing to re-read the gateway, then shows the result.
final class EventFeePaymentCheckRequested extends EventFeePaymentEvent {
  const EventFeePaymentCheckRequested();
}
