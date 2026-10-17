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
}

class PaymentCubit extends Cubit<PaymentState> {
  PaymentCubit(this.repository, this.memberships, this.accountId, this.companyId, this.membershipId)
    : super(const PaymentState());
  final PaymentRepository repository;
  final MembershipRepository memberships;
  final String accountId, companyId, membershipId;
  Future<PaymentState> _snapshot({String? payUrl}) async {
    final member = await memberships.membership(companyId, membershipId);
    final terms = await memberships.packageSubscriptions(companyId, membershipId);
    final pending = terms
        .map((r) => jsonObject(r['subscription']))
        .where((r) => r['status'] == 'PENDING')
        .firstOrNull;
    final invoiceId = (pending?['billingInvoiceId'] ?? member['billingInvoiceId']) as String?;
    member['paymentInvoiceId'] = invoiceId;
    member['paymentPending'] =
        pending?['billingInvoiceId'] != null || member['status'] == 'PENDING_FEE';
    if (invoiceId == null) return PaymentState(member: member);
    var attempt = await repository.attempts.read(accountId, invoiceId);
    final intentId = attempt?['paymentIntentId'] as String?;
    final status = intentId == null ? null : await repository.status(companyId, intentId);
    final intent = status == null ? <String, dynamic>{} : jsonObject(status['intent']);
    final invoice = status == null ? <String, dynamic>{} : jsonObject(status['invoice']);
    final terminal = const ['FAILED', 'CANCELLED', 'EXPIRED'].contains(intent['status']);
    if (terminal && (intent['providerAmountPaid'] as num? ?? 0) == 0) {
      await repository.attempts.remove(accountId, invoiceId);
      attempt = null;
    }
    if (invoice['status'] == 'PAID' || invoice['status'] == 'VOID') {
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
      final attempt = known ?? {'clientRequestId': newPaymentRequestId()};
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
      final next = await _snapshot(payUrl: result['payUrl'] as String?);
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

  bool canIssueReceipt(Json transaction) =>
      transaction['transactionType'] == 'PAYMENT' &&
      transaction['status'] == 'SUCCEEDED' &&
      transaction['verifiedAt'] != null &&
      (transaction['amount'] as num? ?? 0) > 0 &&
      !state.receipts.any((r) => r['paymentTransactionId'] == transaction['paymentTransactionId']);

  Future<void> issueReceipt(Json transaction) async {
    if (state.busy || state.loading || state.failure != null || !canIssueReceipt(transaction)) {
      return;
    }
    final invoiceId = state.member?['paymentInvoiceId'] as String?;
    final transactionId = transaction['paymentTransactionId'] as String?;
    if (invoiceId == null || transactionId == null) return;
    emit(_copy(busy: true, clearRecord: true));
    try {
      final receipt = await repository.issueReceipt(companyId, invoiceId, transactionId);
      // Preserve the server confirmation even if the subsequent list refresh fails.
      if (isClosed) return;
      emit(_copy(busy: true, selectedRecord: receipt));
      final next = await _snapshot(payUrl: state.payUrl);
      if (!isClosed) {
        emit(next);
        emit(_copy(selectedRecord: receipt));
      }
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
