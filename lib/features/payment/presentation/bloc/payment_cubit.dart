import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../../membership/data/membership_repository.dart';
import '../../data/payment_repository.dart';
import '../membership_checkout_request.dart';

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
    this.purchase,
    this.package,
    this.notice,
    this.historyLoaded = false,
  });
  final Json? member, attempt, status, selectedRecord;
  final Json? purchase, package;
  final String? notice;
  final bool historyLoaded;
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
      status == null ? null : jsonObject(status!['intent'] ?? {})['status'] as String?;
  bool get _idle => !busy && !loading && failure == null;
  bool get hasUnsettledFunds =>
      (jsonObject(status?['intent'] ?? {})['providerAmountPaid'] as num? ?? 0) > 0 ||
      (jsonObject(status?['invoice'] ?? {})['paidAmount'] as num? ?? 0) > 0;
  bool get canCheckout =>
      _idle &&
      _payable &&
      !hasUnsettledFunds &&
      jsonObject(status?['invoice'] ?? {})['status'] == 'ISSUED';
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
  Future<PaymentState> _snapshot({String? payUrl, bool reconcile = true, String? notice}) async {
    final member = await memberships.membership(companyId, membershipId);
    final terms = await memberships.packageSubscriptions(companyId, membershipId);
    final pending = terms
        .where((r) => jsonObject(r['subscription'])['status'] == 'PENDING')
        .firstOrNull;
    final purchase = pending == null ? null : jsonObject(pending['subscription']);
    final package = pending == null ? null : jsonObject(pending['packageVersion']);
    final linked = terms.any(
      (r) => jsonObject(r['subscription'])['billingInvoiceId'] == member['billingInvoiceId'],
    );
    final invoiceId =
        (purchase?['billingInvoiceId'] ??
                (member['status'] == 'PENDING_FEE' && !linked ? member['billingInvoiceId'] : null))
            as String?;
    member['paymentInvoiceId'] = invoiceId;
    member['paymentPending'] = invoiceId != null;
    member['pendingSubscriptionId'] = purchase?['subscriptionId'];
    if (invoiceId == null) {
      return PaymentState(
        member: member,
        purchase: purchase,
        package: package,
        notice: notice ?? state.notice,
      );
    }
    final attempt = await repository.attempts.read(accountId, invoiceId);
    final intentId = attempt?['paymentIntentId'] as String?;
    final result = intentId == null ? null : await repository.status(companyId, intentId);
    final invoice = result == null
        ? await repository.checkoutSummary(companyId, invoiceId)
        : jsonObject(result['invoice']);
    final intent = jsonObject(result?['intent'] ?? {});
    final terminal = const ['FAILED', 'CANCELLED', 'EXPIRED'].contains(intent['status']);
    if (terminal && (intent['providerAmountPaid'] as num? ?? 0) == 0) {
      await repository.attempts.remove(accountId, invoiceId);
    }
    if (reconcile &&
        const ['PAID', 'VOID'].contains(invoice['status']) &&
        purchase?['subscriptionId'] is String) {
      await memberships.reconcilePackage(
        companyId,
        membershipId,
        purchase!['subscriptionId'] as String,
      );
      return _snapshot(
        reconcile: false,
        notice: invoice['status'] == 'PAID'
            ? 'Đã xác nhận thanh toán. Kỳ gói được cập nhật theo thời gian đã đăng ký.'
            : 'Yêu cầu thanh toán đã được hủy. Gói đang sử dụng được giữ nguyên.',
      );
    }
    if (const ['PAID', 'VOID'].contains(invoice['status'])) member['paymentPending'] = false;
    return PaymentState(
      member: member,
      purchase: purchase,
      package: package,
      attempt: attempt,
      notice: notice,
      status: {'invoice': invoice, 'intent': intent},
      payUrl: terminal || member['paymentPending'] != true ? null : payUrl,
    );
  }

  Future<String?> checkout({MembershipCheckoutRequest? expected}) async {
    if (!state.canCheckout) return null;
    if (expected != null &&
        (state.member?['paymentInvoiceId'] != expected.invoiceId ||
            state.purchase?['subscriptionId'] != expected.subscriptionId)) {
      emit(
        _copy(failure: const AppFailure(FailureCategory.conflict, code: 'PAYMENT_SOURCE_CHANGED')),
      );
      return null;
    }
    final invoice = jsonObject(state.status?['invoice'] ?? {});
    if (expected?.expectedAmount != null && invoice['totalAmount'] != expected!.expectedAmount) {
      emit(
        _copy(failure: const AppFailure(FailureCategory.conflict, code: 'PAYMENT_AMOUNT_CHANGED')),
      );
      return null;
    }
    if (state.canRestart) return restart();
    if (state.canResume) return resume();
    return launch(recover: state.attempt != null);
  }

  Future<void> loadHistory() async {
    final invoiceId = state.member?['paymentInvoiceId'];
    if (invoiceId is! String || state.busy || state.loading) return;
    emit(_copy(busy: true));
    try {
      final transactions = await repository.transactions(companyId, invoiceId, 1);
      final receipts = await repository.receipts(companyId, invoiceId);
      if (!isClosed) {
        emit(
          PaymentState(
            member: state.member,
            purchase: state.purchase,
            package: state.package,
            attempt: state.attempt,
            status: state.status,
            payUrl: state.payUrl,
            notice: state.notice,
            transactions: transactions.items,
            total: transactions.total,
            receipts: receipts,
            historyLoaded: true,
          ),
        );
      }
    } catch (e) {
      if (!isClosed) emit(_copy(failure: _asFailure(e)));
    }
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
    purchase: state.purchase,
    package: state.package,
    notice: state.notice,
    historyLoaded: state.historyLoaded,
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
  Future<String?> launch({bool recover = false}) async {
    if (state.busy ||
        state.loading ||
        state.member?['paymentInvoiceId'] == null ||
        state.member?['paymentPending'] != true ||
        (!recover && !state.canLaunch)) {
      return null;
    }
    final invoiceId = state.member!['paymentInvoiceId'] as String;
    emit(_copy(busy: true));
    try {
      final known = await repository.attempts.read(accountId, invoiceId);
      if (recover && known == null) {
        if (!isClosed) emit(_copy());
        return null;
      }
      return await _start(invoiceId, known ?? {'clientRequestId': newPaymentRequestId()});
    } catch (error) {
      if (!isClosed) emit(_copy(failure: _asFailure(error)));
      return null;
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
    final open = openIntentStatuses.contains(intent['status']);
    final invoice = await repository.checkoutSummary(companyId, invoiceId);
    final valid =
        open &&
        invoice['status'] == 'ISSUED' &&
        (invoice['paidAmount'] as num? ?? 0) == 0 &&
        (intent['providerAmountPaid'] as num? ?? 0) == 0;
    if (!isClosed) {
      emit(
        PaymentState(
          member: state.member,
          purchase: state.purchase,
          package: state.package,
          attempt: saved,
          status: {'invoice': invoice, 'intent': intent},
          payUrl: valid ? payUrl : null,
        ),
      );
    }
    if (!valid) {
      await load();
      return null;
    }
    final uri = payUrl == null ? null : Uri.tryParse(payUrl);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.userInfo.isNotEmpty ||
        !(uri.host == 'payos.vn' || uri.host.endsWith('.payos.vn'))) {
      throw const AppFailure(FailureCategory.validation, code: 'PAYMENT_LINK_INVALID');
    }
    return payUrl;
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
      if (!isClosed) {
        emit(
          PaymentState(
            member: next.member,
            purchase: next.purchase,
            package: next.package,
            status: next.status,
            notice: 'Đã hủy yêu cầu chưa thanh toán. Gói đang sử dụng được giữ nguyên.',
          ),
        );
      }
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
            purchase: old.purchase,
            package: old.package,
            notice: old.notice,
            historyLoaded: true,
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
