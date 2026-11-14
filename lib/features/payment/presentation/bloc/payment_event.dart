part of 'payment_bloc.dart';

sealed class PaymentEvent {
  const PaymentEvent();
}

final class PaymentCheckoutRequested extends PaymentEvent with Reply<String?> {
  PaymentCheckoutRequested({this.expected});
  final MembershipCheckoutRequest? expected;
}

final class PaymentLoadHistoryRequested extends PaymentEvent {
  const PaymentLoadHistoryRequested();
}

final class PaymentLoadRequested extends PaymentEvent with Reply<void> {
  PaymentLoadRequested();
}

final class PaymentLaunchRequested extends PaymentEvent with Reply<String?> {
  PaymentLaunchRequested({this.recover = false});
  final bool recover;
}

/// Asks again for the open attempt with the SAME saved key. Returns the link only while PayOS still accepts it;
/// an attempt PayOS cancelled or expired comes back finished and [PaymentState.canRestart] offers a new one.
final class PaymentResumeRequested extends PaymentEvent with Reply<String?> {
  PaymentResumeRequested();
}

/// Starts a new attempt after the previous one ended; the finished key is never reused.
final class PaymentRestartRequested extends PaymentEvent with Reply<String?> {
  PaymentRestartRequested();
}

final class PaymentSynchronizeRequested extends PaymentEvent {
  const PaymentSynchronizeRequested();
}

final class PaymentCancelPendingPurchaseRequested extends PaymentEvent with Reply<void> {
  PaymentCancelPendingPurchaseRequested();
}

final class PaymentRefreshRequested extends PaymentEvent {
  const PaymentRefreshRequested();
}
