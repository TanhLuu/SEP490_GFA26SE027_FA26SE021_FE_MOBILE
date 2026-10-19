import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../../community/presentation/bloc/community_cubits.dart';
import '../../../payment/data/payment_repository.dart';

final class EventFeePaymentState {
  const EventFeePaymentState({
    this.intentStatus,
    this.paymentStatus,
    this.payUrl,
    this.busy = false,
    this.failure,
    this.started = false,
  });

  /// Billing payment intent status (CREATED, PENDING, SUCCEEDED, FAILED, …); null before the first attempt.
  final String? intentStatus;
  final Json? paymentStatus;

  /// Checkout page of the configured gateway (PayOS); only from the launch response, never stored.
  final String? payUrl;
  final bool busy;
  final AppFailure? failure;

  /// An attempt exists for this invoice (its request id is kept so a retry never charges twice).
  final bool started;

  bool get paid => intentStatus == 'SUCCEEDED';
  bool get closed => intentStatus == 'VOID';
  bool get requiresReconciliation =>
      !paid &&
      (jsonObject(paymentStatus?['intent'] ?? <String, Object?>{})['providerAmountPaid'] as num? ??
              0) >
          0;
}

/// Pays the Billing invoice of a paid-event registration. The registration itself is confirmed by the
/// Backend once Billing records the verified payment; this screen only launches and checks the payment.
class EventFeePaymentCubit extends Cubit<EventFeePaymentState> {
  EventFeePaymentCubit(
    this._payments,
    this._accountId,
    this._companyId,
    this._invoiceId, {
    this.onPaid,
  }) : super(const EventFeePaymentState());
  final PaymentRepository _payments;
  final String _accountId;
  final String _companyId;
  final String _invoiceId;
  Json? _lastStatus;

  /// Re-reads the event screen once the payment succeeded.
  final Future<void> Function()? onPaid;

  Future<void> start() async {
    try {
      final attempt = await _payments.attempts.read(_accountId, _invoiceId);
      final intentId = attempt?['paymentIntentId'] as String?;
      if (intentId == null) {
        if (!isClosed) emit(EventFeePaymentState(started: attempt != null));
        return;
      }
      final status = await _intentStatus(intentId);
      if (!isClosed) {
        emit(EventFeePaymentState(started: true, intentStatus: status, paymentStatus: _lastStatus));
      }
    } catch (error) {
      if (!isClosed) emit(EventFeePaymentState(failure: communityFailure(error)));
    }
  }

  /// Creates (or recovers, with the same request id) the payment intent and exposes its checkout URL.
  Future<void> pay() async {
    if (state.busy || state.paid || state.closed || state.requiresReconciliation) return;
    emit(
      EventFeePaymentState(busy: true, started: state.started, intentStatus: state.intentStatus),
    );
    try {
      final known = await _payments.attempts.read(_accountId, _invoiceId);
      final attempt = known ?? {'clientRequestId': newPaymentRequestId()};
      // Persist BEFORE POST. A lost response must be recovered with this exact key.
      await _payments.attempts.write(_accountId, _invoiceId, attempt);
      final result = await _payments.launch(
        _companyId,
        _invoiceId,
        attempt['clientRequestId'] as String,
      );
      final intent = jsonObject(result['intent']);
      _lastStatus = {'intent': intent, 'invoice': <String, Object?>{}};
      await _payments.attempts.write(_accountId, _invoiceId, {
        ...attempt,
        'clientRequestId': intent['clientRequestId'] ?? attempt['clientRequestId'],
        'paymentIntentId': intent['paymentIntentId'],
      });
      if (const ['FAILED', 'CANCELLED', 'EXPIRED'].contains(intent['status']) &&
          (intent['providerAmountPaid'] as num? ?? 0) == 0) {
        await _payments.attempts.remove(_accountId, _invoiceId);
      }
      if (isClosed) return;
      if (const ['CANCELLED', 'EXPIRED', 'FAILED'].contains(intent['status'])) {
        final synchronized = await _intentStatus(intent['paymentIntentId'] as String);
        if (!isClosed) {
          emit(
            EventFeePaymentState(
              started: synchronized != 'VOID',
              intentStatus: synchronized,
              paymentStatus: _lastStatus,
            ),
          );
        }
        if (synchronized == 'VOID') await onPaid?.call();
        return;
      }
      emit(
        EventFeePaymentState(
          started: true,
          intentStatus: intent['status']?.toString(),
          paymentStatus: _lastStatus,
          payUrl: result['payUrl'] as String?,
        ),
      );
    } catch (error) {
      if (!isClosed) {
        emit(
          EventFeePaymentState(
            started: true,
            intentStatus: state.intentStatus,
            failure: communityFailure(error),
          ),
        );
      }
    }
  }

  /// Asks Billing to re-read the gateway, then shows the result.
  Future<void> check() async {
    if (state.busy) return;
    final attempt = await _payments.attempts.read(_accountId, _invoiceId);
    final intentId = attempt?['paymentIntentId'] as String?;
    if (intentId == null) return;
    emit(
      EventFeePaymentState(
        busy: true,
        started: true,
        intentStatus: state.intentStatus,
        payUrl: state.payUrl,
      ),
    );
    try {
      await _payments.refresh(_companyId, intentId);
      final status = await _intentStatus(intentId);
      if (isClosed) return;
      emit(
        EventFeePaymentState(
          started: status != 'VOID',
          intentStatus: status,
          paymentStatus: _lastStatus,
          payUrl: const ['SUCCEEDED', 'VOID', 'CANCELLED', 'EXPIRED'].contains(status)
              ? null
              : state.payUrl,
        ),
      );
      if (status == 'SUCCEEDED' || status == 'VOID') await onPaid?.call();
    } catch (error) {
      if (!isClosed) {
        emit(
          EventFeePaymentState(
            started: true,
            intentStatus: state.intentStatus,
            payUrl: state.payUrl,
            failure: communityFailure(error),
          ),
        );
      }
    }
  }

  Future<String?> _intentStatus(String intentId) async {
    final result = await _payments.status(_companyId, intentId);
    _lastStatus = result;
    final intent = jsonObject(result['intent']);
    if (const ['FAILED', 'CANCELLED', 'EXPIRED'].contains(intent['status']) &&
        (intent['providerAmountPaid'] as num? ?? 0) == 0) {
      await _payments.attempts.remove(_accountId, _invoiceId);
    }
    return jsonObject(result['invoice'])['status'] == 'VOID'
        ? 'VOID'
        : jsonObject(result['intent'])['status']?.toString();
  }
}
