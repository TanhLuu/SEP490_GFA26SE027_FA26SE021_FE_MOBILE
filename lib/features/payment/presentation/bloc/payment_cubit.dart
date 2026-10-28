import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../../membership/data/membership_repository.dart';
import '../../data/payment_repository.dart';

final class PaymentState {
  const PaymentState({
    this.member,
    this.attempt,
    this.status,
    this.payUrl,
    this.transactions = const [],
    this.receipts = const [],
    this.page = 1,
    this.total = 0,
    this.loading = false,
    this.busy = false,
    this.failure,
    this.selectedRecord,
  });
  final Json? member, attempt, status, selectedRecord;
  final String? payUrl;
  final List<Json> transactions, receipts;
  final int page, total;
  final bool loading, busy;
  final AppFailure? failure;
  bool get canLaunch =>
      member?['paymentInvoiceId'] != null &&
      member?['paymentPending'] == true &&
      attempt == null &&
      !busy &&
      !loading &&
      failure == null;

  String? get intentStatus =>
      status == null ? null : jsonObject(status!['intent'])['status'] as String?;
  bool get _idle => !busy && !loading && failure == null;
  bool get _payable =>
      member?['paymentInvoiceId'] != null &&
      member?['paymentPending'] == true &&
      !const [
        'PAID',
        'VOID',
      ].contains(jsonObject(status?['invoice'] ?? <String, Object?>{})['status']);

  /// The saved attempt is still open: the server checks it with PayOS and hands back its link.
  bool get canResume =>
      _payable &&
      attempt?['paymentIntentId'] != null &&
      openIntentStatuses.contains(intentStatus) &&
      _idle;

  /// The saved attempt ended (cancelled, expired or failed) while the fee still waits: a new one may start.
  bool get canRestart =>
      _payable &&
      attempt?['paymentIntentId'] != null &&
      const ['FAILED', 'CANCELLED', 'EXPIRED'].contains(intentStatus) &&
      (jsonObject(status?['intent'] ?? <String, Object?>{})['providerAmountPaid'] as num? ?? 0) ==
          0 &&
      _idle;
}

const openIntentStatuses = ['CREATED', 'PENDING'];

class PaymentCubit extends Cubit<PaymentState> {
  PaymentCubit(this.repository, this.memberships, this.accountId, this.companyId, this.membershipId)
    : super(const PaymentState());
  final PaymentRepository repository;
  final MembershipRepository memberships;
  final String accountId, companyId, membershipId;
  Future<PaymentState> _snapshot({String? payUrl, bool reconcile = true}) async {
    final member = await memberships.membership(companyId, membershipId);
    final terms = await memberships.packageSubscriptions(companyId, membershipId);
    final pending = terms
        .map((r) => jsonObject(r['subscription']))
        .where((r) => r['status'] == 'PENDING')
        .firstOrNull;
    final linked = terms
        .map((r) => jsonObject(r['subscription']))
        .any(
          (r) =>
              r['billingInvoiceId'] != null && r['billingInvoiceId'] == member['billingInvoiceId'],
        );
    final invoiceId =
        (pending?['billingInvoiceId'] ??
                (member['status'] == 'PENDING_FEE' && !linked ? member['billingInvoiceId'] : null))
            as String?;
    member['paymentInvoiceId'] = invoiceId;
    member['paymentPending'] = invoiceId != null;
    member['pendingSubscriptionId'] = pending?['subscriptionId'];
    if (invoiceId == null) return PaymentState(member: member);
    final attempt = await repository.attempts.read(accountId, invoiceId);
    final intentId = attempt?['paymentIntentId'] as String?;
    final status = intentId == null ? null : await repository.status(companyId, intentId);
    final intent = jsonObject(status?['intent'] ?? <String, Object?>{});
    final terminal = const ['FAILED', 'CANCELLED', 'EXPIRED'].contains(intent['status']);
    if (terminal && (intent['providerAmountPaid'] as num? ?? 0) == 0) {
      await repository.attempts.remove(accountId, invoiceId);
    }
    if (reconcile &&
        jsonObject(status?['invoice'] ?? <String, Object?>{})['status'] == 'VOID' &&
        pending?['subscriptionId'] is String) {
      await memberships.reconcilePackage(
        companyId,
        membershipId,
        pending!['subscriptionId'] as String,
      );
      return _snapshot(reconcile: false);
    }
    if (const [
      'VOID',
      'PAID',
    ].contains(jsonObject(status?['invoice'] ?? <String, Object?>{})['status'])) {
      member['paymentPending'] = false;
    }
    final transactions = await repository.transactions(companyId, invoiceId, 1);
    final receipts = await repository.receipts(companyId, invoiceId);
    return PaymentState(
      member: member,
      attempt: attempt,
      status: status,
      payUrl: terminal || member['paymentPending'] != true ? null : payUrl,
      transactions: transactions.items,
      total: transactions.total,
      receipts: receipts,
    );
  }

  Future<void> load() async {
    if (state.loading || state.busy) return;
    emit(_copy(loading: true));
    try {
      final next = await _snapshot(payUrl: state.payUrl);
      if (!isClosed) emit(next);
    } catch (error) {
      if (!isClosed) emit(_copy(failure: _asFailure(error)));
    }
  }

  AppFailure _asFailure(Object error) =>
      error is AppFailure ? error : const AppFailure(FailureCategory.unexpected);
  PaymentState _copy({
    bool busy = false,
    bool loading = false,
    AppFailure? failure,
    Json? attempt,
    Json? selectedRecord,
    bool clearRecord = false,
  }) => PaymentState(
    selectedRecord: clearRecord ? null : selectedRecord ?? state.selectedRecord,
    member: state.member,
    attempt: attempt ?? state.attempt,
    status: state.status,
    payUrl: state.payUrl,
    transactions: state.transactions,
    receipts: state.receipts,
    page: state.page,
    total: state.total,
    busy: busy,
    loading: loading,
    failure: failure,
  );
  Future<void> launch({bool recover = false}) async {
    if (state.busy ||
        state.loading ||
        state.member?['paymentInvoiceId'] == null ||
        state.member?['paymentPending'] != true ||
        (!recover && !state.canLaunch)) {
      return;
    }
    final invoiceId = state.member!['paymentInvoiceId'] as String;
    emit(_copy(busy: true));
    try {
      final known = await repository.attempts.read(accountId, invoiceId);
      if (known != null && !recover) {
        if (!isClosed) emit(_copy(attempt: known));
        return;
      }
      if (recover && known == null) {
        if (!isClosed) emit(_copy());
        return;
      }
      await _start(invoiceId, known ?? {'clientRequestId': newPaymentRequestId()});
    } catch (error) {
      if (!isClosed) emit(_copy(failure: _asFailure(error)));
    }
  }

  /// Asks again for the open attempt with the SAME saved key. Returns the link only while PayOS still accepts it;
  /// an attempt PayOS cancelled or expired comes back finished and [PaymentState.canRestart] offers a new one.
  Future<String?> resume() async {
    if (!state.canResume) return null;
    final invoiceId = state.member!['paymentInvoiceId'] as String;
    emit(_copy(busy: true));
    try {
      return await _start(invoiceId, state.attempt!);
    } catch (error) {
      if (!isClosed) emit(_copy(failure: _asFailure(error)));
      return null;
    }
  }

  /// Starts a new attempt after the previous one ended; the finished key is never reused.
  Future<String?> restart() async {
    if (!state.canRestart) return null;
    final invoiceId = state.member!['paymentInvoiceId'] as String;
    emit(_copy(busy: true));
    try {
      return await _start(invoiceId, {'clientRequestId': newPaymentRequestId()});
    } catch (error) {
      if (!isClosed) emit(_copy(failure: _asFailure(error)));
      return null;
    }
  }

  Future<String?> _start(String invoiceId, Json attempt) async {
    // Persist BEFORE POST. A lost response must be recovered with this exact key.
    await repository.attempts.write(accountId, invoiceId, attempt);
    if (!isClosed) emit(_copy(busy: true, attempt: attempt));
    final result = await repository.launch(
      companyId,
      invoiceId,
      attempt['clientRequestId'] as String,
    );
    final intent = jsonObject(result['intent']);
    final saved = {
      ...attempt,
      'paymentIntentId': intent['paymentIntentId'],
      'clientRequestId': intent['clientRequestId'] ?? attempt['clientRequestId'],
    };
    await repository.attempts.write(accountId, invoiceId, saved);
    final payUrl = result['payUrl'] as String?;
    final open = intent['status'] == null || openIntentStatuses.contains(intent['status']);
    final next = await _snapshot(payUrl: open ? payUrl : null);
    if (!isClosed) emit(next);
    return open ? payUrl : null;
  }

  Future<void> synchronize() => state.attempt?['paymentIntentId'] != null ? refresh() : load();

  Future<void> cancelPendingPurchase() async {
    final purchase = state.member?['pendingSubscriptionId'];
    if (purchase is! String || state.busy || state.loading) return;
    emit(_copy(busy: true));
    try {
      await memberships.cancelPackage(companyId, membershipId, purchase);
      final invoiceId = state.member?['paymentInvoiceId'];
      if (invoiceId is String) await repository.attempts.remove(accountId, invoiceId);
      final next = await _snapshot();
      if (!isClosed) emit(next);
    } catch (error) {
      if (!isClosed) emit(_copy(failure: _asFailure(error)));
    }
  }

  Future<void> refresh() async {
    if (state.busy || state.loading || state.attempt?['paymentIntentId'] == null) return;
    emit(_copy(busy: true));
    try {
      await repository.refresh(companyId, state.attempt!['paymentIntentId'] as String);
      final next = await _snapshot();
      if (!isClosed) emit(next);
    } catch (error) {
      if (!isClosed) emit(_copy(failure: _asFailure(error)));
    }
  }

  Future<void> inspectReceipt(String id) async {
    if (state.busy || state.loading) return;
    emit(_copy(busy: true, clearRecord: true));
    try {
      final record = await repository.receipt(companyId, id);
      if (!isClosed) emit(_copy(selectedRecord: record));
    } catch (error) {
      if (!isClosed) emit(_copy(failure: _asFailure(error)));
    }
  }

  void closeRecord() {
    if (!state.busy && !state.loading) emit(_copy(clearRecord: true, failure: state.failure));
  }

  Future<void> more() async {
    if (state.busy || state.loading) return;
    final old = state;
    emit(_copy(busy: true));
    try {
      final result = await repository.transactions(
        companyId,
        old.member!['paymentInvoiceId'] as String,
        old.page + 1,
      );
      if (!isClosed) {
        emit(
          PaymentState(
            member: old.member,
            attempt: old.attempt,
            status: old.status,
            payUrl: old.payUrl,
            transactions: [...old.transactions, ...result.items],
            page: result.page,
            total: result.total,
            receipts: old.receipts,
          ),
        );
      }
    } catch (error) {
      if (!isClosed) emit(_copy(failure: _asFailure(error)));
    }
  }
}
