import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../../company/presentation/widgets/company_standing.dart';
import '../../../membership/presentation/pages/package_promotion.dart' show formatMoney;
import '../../../membership/presentation/pages/membership_package_review.dart';
import '../../../membership/presentation/workflow_messages.dart';
import '../bloc/payment_cubit.dart';
import '../membership_checkout_request.dart';
import '../widgets/payos_facts.dart';

class MembershipPaymentView extends StatefulWidget {
  const MembershipPaymentView({super.key, this.checkout});
  final MembershipCheckoutRequest? checkout;
  @override
  State<MembershipPaymentView> createState() => _MembershipPaymentViewState();
}

class _MembershipPaymentViewState extends State<MembershipPaymentView> with WidgetsBindingObserver {
  bool _autoTried = false, _opening = false;
  String? _launchError;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) context.read<PaymentCubit>().synchronize();
  }

  Future<void> _pay({MembershipCheckoutRequest? expected}) async {
    if (_opening) return;
    setState(() {
      _opening = true;
      _launchError = null;
    });
    final cubit = context.read<PaymentCubit>();
    try {
      if (expected == null && cubit.state.failure != null) await cubit.load();
      final url = await cubit.checkout(expected: expected);
      if (url == null || !mounted) return;
      final uri = Uri.tryParse(url);
      if (uri == null ||
          uri.scheme != 'https' ||
          uri.userInfo.isNotEmpty ||
          !(uri.host == 'payos.vn' || uri.host.endsWith('.payos.vn'))) {
        setState(() => _launchError = 'Đường dẫn thanh toán không hợp lệ.');
        return;
      }
      if (!await launchUrl(uri, mode: LaunchMode.inAppBrowserView) && mounted) {
        setState(
          () => _launchError = 'Chưa mở được PayOS. Bạn có thể thử lại cùng khoản thanh toán.',
        );
      }
    } catch (_) {
      if (mounted) setState(() => _launchError = 'Chưa mở được PayOS. Vui lòng thử lại.');
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) => CompanyStandingBuilder(
    builder: (context, suspended, _) => BlocConsumer<PaymentCubit, PaymentState>(
      listener: (context, state) {
        if (!_autoTried &&
            widget.checkout != null &&
            !state.loading &&
            !state.busy &&
            state.member != null) {
          _autoTried = true;
          if (!suspended && state.failure == null) _pay(expected: widget.checkout);
        }
      },
      builder: (context, state) {
        final cubit = context.read<PaymentCubit>();
        final invoice = jsonObject(state.status?['invoice'] ?? {});
        final pending = state.member?['paymentPending'] == true;
        final amount = invoice['remainingAmount'] as num? ?? invoice['totalAmount'] as num? ?? 0;
        final busy = state.loading || state.busy || _opening;
        final operation = state.purchase?['operation'];
        final changedPrice = state.failure?.code == 'PAYMENT_AMOUNT_CHANGED';
        return Scaffold(
          appBar: AppBar(
            title: const Text('Thanh toán gói hội viên'),
            actions: [
              IconButton(
                tooltip: 'Cập nhật thanh toán',
                onPressed: busy ? null : cubit.synchronize,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          bottomNavigationBar: pending
              ? SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screen,
                      vertical: AppSpacing.s3,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!state.hasUnsettledFunds && !suspended)
                          FilledButton(
                            onPressed: busy || (state.failure != null && !changedPrice)
                                ? null
                                : () => _pay(),
                            child: Text(
                              _opening
                                  ? 'Đang mở PayOS…'
                                  : busy
                                  ? 'Đang cập nhật…'
                                  : '${state.attempt == null ? 'Thanh toán' : 'Tiếp tục thanh toán'} ${formatMoney(amount)}',
                            ),
                          ),
                        TextButton(
                          onPressed: busy || state.hasUnsettledFunds
                              ? null
                              : () async {
                                  final confirmed = await showPackageReview(
                                    context,
                                    title: 'Hủy yêu cầu chưa thanh toán?',
                                    message:
                                        'Hóa đơn đang chờ sẽ được hủy. Gói đang dùng và thời hạn đã thanh toán giữ nguyên.',
                                    confirmLabel: 'Hủy yêu cầu',
                                  );
                                  if (confirmed && context.mounted) {
                                    await cubit.cancelPendingPurchase();
                                  }
                                },
                          child: const Text('Hủy yêu cầu thanh toán'),
                        ),
                      ],
                    ),
                  ),
                )
              : null,
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
              if (busy) const LinearProgressIndicator(),
              if (state.notice != null)
                InlineAlert(tone: AlertTone.success, message: state.notice!),
              if (state.failure != null)
                if (changedPrice)
                  const InlineAlert(
                    tone: AlertTone.warning,
                    message:
                        'Số tiền trên hóa đơn đã khác thông tin vừa xem. Kiểm tra số tiền bên dưới rồi xác nhận thanh toán nếu đồng ý.',
                  )
                else
                  RecordError(
                    failure: state.failure!,
                    reload: cubit.load,
                    message: workflowFailure(state.failure!),
                  ),
              if (_launchError != null) InlineAlert(tone: AlertTone.danger, message: _launchError!),
              if (suspended)
                const InlineAlert(
                  tone: AlertTone.warning,
                  message: 'Doanh nghiệp đang bị đình chỉ nên chưa thể bắt đầu thanh toán.',
                ),
              if (pending) ...[
                const SectionTitle('Khoản thanh toán của bạn'),
                RecordCard(
                  title: textOf(state.package ?? {}, 'name').isEmpty
                      ? 'Gói hội viên'
                      : textOf(state.package!, 'name'),
                  children: [
                    Text(
                      operation == 'CHANGE_PLAN'
                          ? 'Đổi gói ngay sau thanh toán'
                          : operation == 'RENEW'
                          ? 'Gia hạn kỳ tiếp theo'
                          : 'Đăng ký gói hội viên',
                    ),
                    Text(formatMoney(amount), style: AppTypography.titleLarge),
                    if (state.package?['billingCycle'] != null)
                      Text(
                        state.package!['billingCycle'] == 'YEARLY'
                            ? 'Chu kỳ 1 năm'
                            : 'Chu kỳ 1 tháng',
                      ),
                    if (invoice['discountAmount'] is num && (invoice['discountAmount'] as num) > 0)
                      Text('Đã giảm ${formatMoney(invoice['discountAmount'] as num)}'),
                    RecordFacts(row: invoice, fields: const {'dueAt': 'Hạn thanh toán'}),
                  ],
                ),
                if (operation == 'CHANGE_PLAN')
                  const Text(
                    'Sau xác nhận thanh toán, gói mới bắt đầu ngay. Phần thời gian còn lại của gói cũ không hoàn tiền hoặc quy đổi.',
                  ),
                if (state.hasUnsettledFunds)
                  const InlineAlert(
                    tone: AlertTone.warning,
                    message: 'Đã ghi nhận tiền. Hệ thống đang đối soát; không chuyển thêm tiền.',
                  ),
                const SizedBox(height: AppSpacing.s3),
                const Text(
                  'PayOS · Chuyển khoản VietQR. Đóng trang PayOS để quay lại; kết quả sẽ được cập nhật tự động.',
                ),
                ExpansionTile(
                  title: const Text('Chi tiết giao dịch & biên nhận'),
                  onExpansionChanged: (open) {
                    if (open && !state.historyLoaded) cubit.loadHistory();
                  },
                  children: [
                    if (!state.historyLoaded)
                      TextButton(
                        onPressed: busy ? null : cubit.loadHistory,
                        child: const Text('Tải chi tiết giao dịch'),
                      ),
                    for (final entry in state.transactions)
                      RecordFacts(
                        row: entry,
                        fields: const {
                          'transactionType': 'Loại',
                          'amount': 'Số tiền',
                          'status': 'Trạng thái',
                        },
                      ),
                    if (state.historyLoaded && state.transactions.isEmpty)
                      const Text('Chưa có giao dịch.'),
                    if (state.page * 20 < state.total)
                      TextButton(
                        onPressed: busy ? null : cubit.more,
                        child: const Text('Tải thêm'),
                      ),
                    for (final receipt in state.receipts)
                      ListTile(
                        title: Text(textOf(receipt, 'receiptNumber')),
                        subtitle: Text(textOf(receipt, 'issuedAt')),
                        onTap: busy
                            ? null
                            : () async {
                                await cubit.inspectReceipt(textOf(receipt, 'receiptId'));
                                if (!context.mounted || cubit.state.selectedRecord == null) return;
                                await showModalBottomSheet<void>(
                                  useSafeArea: true,
                                  context: context,
                                  showDragHandle: true,
                                  isScrollControlled: true,
                                  builder: (_) => SafeArea(
                                    child: SingleChildScrollView(
                                      padding: const EdgeInsets.all(AppSpacing.screen),
                                      child: RecordFacts(
                                        row: cubit.state.selectedRecord!,
                                        fields: const {
                                          'receiptNumber': 'Số biên nhận',
                                          'amount': 'Số tiền',
                                          'issuedAt': 'Ngày phát hành',
                                          'status': 'Trạng thái',
                                        },
                                      ),
                                    ),
                                  ),
                                );
                                if (!cubit.isClosed) cubit.closeRecord();
                              },
                      ),
                    if (state.status?['intent'] is Map &&
                        jsonObject(state.status!['intent']).isNotEmpty)
                      PayOsFacts(status: state.status!),
                  ],
                ),
              ] else if (!busy && state.member != null) ...[
                const SizedBox(height: AppSpacing.s4),
                const Text('Không có khoản thanh toán đang chờ.'),
                FilledButton(
                  onPressed: () => context.canPop()
                      ? context.pop(true)
                      : context.go('/memberships/detail/${cubit.membershipId}'),
                  child: const Text('Quay lại gói hội viên'),
                ),
              ],
              TextButton(
                onPressed: busy ? null : () => context.push('/payments'),
                child: const Text('Xem lịch sử thanh toán'),
              ),
            ],
          ),
        );
      },
    ),
  );
}
