import '../../../support/presentation/report_support_problem.dart';
import '../../../membership/presentation/workflow_messages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../company/presentation/widgets/company_standing.dart';
import '../../../membership/data/membership_repository.dart';
import '../../../membership/presentation/bloc/membership_cubits.dart';
import '../../../membership/presentation/pages/membership_page.dart';
import '../../data/payment_repository.dart';
import '../bloc/payment_cubit.dart';
import '../widgets/payos_facts.dart';
import '../widgets/transaction_history.dart';
import '../bloc/invoice_history_cubit.dart';
import '../../../../app/router/business_shell.dart';

/// `Thanh toán`: the Company's invoice history (as on BizConnect Web) and fees per membership.
class PaymentsPage extends StatelessWidget {
  const PaymentsPage({super.key});
  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) =>
            MembershipListCubit(context.read<MembershipRepository>(), ownerCompanyId(context))
              ..load(),
      ),
      BlocProvider(
        create: (_) =>
            InvoiceHistoryCubit(context.read<PaymentRepository>(), ownerCompanyId(context))..load(),
      ),
    ],
    child: DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: businessAppBar(context, AppBar(title: const Text('Thanh toán'))),
        body: const Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(AppSpacing.screen, 4, AppSpacing.screen, 0),
              child: TabBar(
                tabs: [
                  Tab(text: 'Lịch sử giao dịch'),
                  Tab(text: 'Theo hội viên'),
                ],
              ),
            ),
            Expanded(child: TabBarView(children: [TransactionHistory(), _MembershipFees()])),
          ],
        ),
      ),
    ),
  );
}

/// Fees grouped by membership: opens each membership's payment page.
class _MembershipFees extends StatelessWidget {
  const _MembershipFees();
  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: BlocBuilder<MembershipListCubit, MembershipListState>(
      builder: (context, state) {
        final cubit = context.read<MembershipListCubit>();
        return RefreshIndicator(
          onRefresh: cubit.load,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
              if (state.loading) const LinearProgressIndicator(),
              if (state.failure != null)
                RecordError(
                  failure: state.failure!,
                  reload: cubit.load,
                  message: workflowFailure(state.failure!),
                ),
              if (!state.loading && state.rows.isEmpty)
                const RecordCard(title: 'Chưa có hội viên để xem khoản phí'),
              for (final member in state.rows)
                RecordCard(
                  // The association's name, never its internal identifier.
                  title: textOf(member, 'tenantName').isEmpty
                      ? 'Hiệp hội'
                      : textOf(member, 'tenantName'),
                  status: textOf(member, 'status'),
                  children: [
                    if (member['billingInvoiceId'] == null)
                      Text(
                        member['status'] == 'PENDING_FEE'
                            ? 'Hóa đơn đang chờ được tạo. Liên hệ hiệp hội nếu cần hỗ trợ.'
                            : 'Chưa có hóa đơn liên kết.',
                      )
                    else
                      FilledButton(
                        onPressed: () =>
                            context.push('/payments/membership/${member['membershipId']}'),
                        child: const Text('Khoản phí và lịch sử'),
                      ),
                  ],
                ),
              if (state.hasMore)
                TextButton(
                  onPressed: state.loading ? null : () => cubit.load(more: true),
                  child: const Text('Tải thêm'),
                ),
            ],
          ),
        );
      },
    ),
  );
}

class PaymentPage extends StatelessWidget {
  const PaymentPage({super.key, required this.membershipId});
  final String membershipId;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => PaymentCubit(
      context.read<PaymentRepository>(),
      context.read<MembershipRepository>(),
      context.read<AuthBloc>().state.account!.id,
      ownerCompanyId(context),
      membershipId,
    )..load(),
    child: const _PaymentView(),
  );
}

class _PaymentView extends StatefulWidget {
  const _PaymentView();
  @override
  State<_PaymentView> createState() => _PaymentViewState();
}

class _PaymentViewState extends State<_PaymentView> with WidgetsBindingObserver {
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

  Future<void> _open(String payUrl) async {
    final uri = Uri.tryParse(payUrl);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
      setState(() => _launchError = 'Đường dẫn thanh toán chưa hợp lệ.');
      return;
    }
    try {
      // PayOS opens in a Custom Tab over the app; closing it returns here and the status re-syncs.
      if (!await launchUrl(uri, mode: LaunchMode.inAppBrowserView) && mounted) {
        setState(() => _launchError = 'Không thể mở ứng dụng thanh toán.');
      }
    } catch (_) {
      if (mounted) setState(() => _launchError = 'Không thể mở ứng dụng thanh toán.');
    }
  }

  @override
  Widget build(BuildContext context) =>
      CompanyStandingBuilder(builder: (context, suspended, reason) => _build(context, suspended));

  // No new payment while the platform has suspended the company; checking an earlier one stays possible.
  Widget _build(BuildContext context, bool suspended) => BlocBuilder<PaymentCubit, PaymentState>(
    builder: (context, state) {
      final cubit = context.read<PaymentCubit>();
      return Scaffold(
        appBar: AppBar(title: const Text('Khoản phí hội viên')),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            if (state.loading || state.busy) const LinearProgressIndicator(),
            if (state.status != null) _AmountHero(invoice: jsonObject(state.status!['invoice'])),
            if (state.status != null)
              ReportSupportProblem(
                tenantId: textOf(jsonObject(state.status!['invoice']), 'tenantId'),
              ),
            if (state.failure != null)
              RecordError(
                failure: state.failure!,
                reload: cubit.load,
                message: workflowFailure(state.failure!),
              ),
            if (_launchError != null) InlineAlert(tone: AlertTone.danger, message: _launchError!),
            if (state.status != null &&
                (jsonObject(state.status!['intent'])['providerAmountPaid'] as num? ?? 0) > 0 &&
                jsonObject(state.status!['invoice'])['status'] != 'PAID')
              const InlineAlert(
                tone: AlertTone.warning,
                message:
                    'Nhà cung cấp đã ghi nhận tiền nhưng hóa đơn chưa được xác nhận đủ. Liên hệ quản trị để đối soát trước khi chuyển thêm tiền.',
              ),
            if (suspended)
              const InlineAlert(
                tone: AlertTone.warning,
                message:
                    'Doanh nghiệp đang bị đình chỉ nên chưa thể bắt đầu thanh toán mới. Khoản đã thanh toán trước đó vẫn được ghi nhận và gói sẽ được kích hoạt khi doanh nghiệp được khôi phục.',
              ),
            const InlineAlert(
              message:
                  'Kết quả từ ứng dụng thanh toán chưa xác nhận hội viên hoạt động. Quay lại và kiểm tra trạng thái hệ thống.',
            ),
            if (state.member != null)
              RecordCard(
                title: 'Hội viên',
                status: textOf(state.member!, 'status'),
                children: [
                  RecordFacts(
                    row: state.member!,
                    fields: const {'startsAt': 'Bắt đầu', 'endsAt': 'Kết thúc'},
                  ),
                  if (state.member!['billingInvoiceId'] == null)
                    const Text('Chưa có hóa đơn liên kết.'),
                ],
              ),
            if (state.status != null)
              RecordCard(
                title: 'Thanh toán',
                status: textOf(jsonObject(state.status!['intent']), 'status'),
                children: [
                  RecordFacts(
                    row: jsonObject(state.status!['invoice']),
                    fields: const {
                      'status': 'Trạng thái hóa đơn',
                      'totalAmount': 'Tổng phí',
                      'paidAmount': 'Đã trả',
                      'remainingAmount': 'Còn lại',
                      'paidAt': 'Thời điểm thanh toán',
                    },
                  ),
                ],
              ),
            if (state.canLaunch && !suspended)
              FilledButton(
                onPressed: () => cubit.launch(),
                child: const Text('Thanh toán khoản phí'),
              ),
            // Every open goes through the server, which checks the link with PayOS first: a link
            // cancelled or expired there is never opened again.
            if (state.canResume && !suspended)
              FilledButton(
                onPressed: () async {
                  setState(() => _launchError = null);
                  final url = await cubit.resume();
                  if (url != null) await _open(url);
                },
                child: Text(state.payUrl != null ? 'Mở cổng thanh toán' : 'Tiếp tục thanh toán'),
              ),
            if (state.canRestart && !suspended) ...[
              const InlineAlert(
                tone: AlertTone.warning,
                message:
                    'Lần thanh toán trước đã kết thúc (đã hủy hoặc hết hạn) và chưa thu tiền. Bạn có thể tạo lần thanh toán mới.',
              ),
              FilledButton(
                onPressed: () async {
                  setState(() => _launchError = null);
                  final url = await cubit.restart();
                  if (url != null) await _open(url);
                },
                child: const Text('Tạo lần thanh toán mới'),
              ),
            ],
            if (state.attempt != null && state.attempt!['paymentIntentId'] == null) ...[
              const Text(
                'Giao dịch chưa xác nhận. Khôi phục cùng mã yêu cầu đã lưu; không tạo khoản thu mới.',
              ),
              OutlinedButton(
                onPressed: state.busy || state.loading || suspended
                    ? null
                    : () => cubit.launch(recover: true),
                child: const Text('Khôi phục giao dịch'),
              ),
            ],
            if (state.status != null) PayOsFacts(status: state.status!),
            if (state.attempt?['paymentIntentId'] != null)
              OutlinedButton(
                onPressed: state.busy || state.loading ? null : cubit.refresh,
                child: const Text('Kiểm tra với nhà cung cấp'),
              ),
            if (state.attempt?['paymentIntentId'] != null &&
                state.payUrl == null &&
                state.member?['paymentPending'] == true &&
                !suspended)
              OutlinedButton(
                onPressed: state.busy || state.loading ? null : () => cubit.launch(recover: true),
                child: const Text('Mở lại trang thanh toán'),
              ),
            OutlinedButton(
              onPressed: state.busy ? null : cubit.load,
              child: const Text('Tải lại trạng thái hệ thống'),
            ),
            if (state.member?['pendingSubscriptionId'] != null)
              TextButton(
                onPressed: state.busy || state.loading
                    ? null
                    : () async {
                        final confirmed = await showConfirmSheet(
                          context,
                          title: 'Hủy yêu cầu mua / gia hạn gói?',
                          message:
                              'Chỉ hủy khoản chưa nhận tiền. Gói đang sử dụng và tư cách hội viên được giữ nguyên.',
                          confirmLabel: 'Hủy yêu cầu',
                        );
                        if (confirmed && context.mounted) await cubit.cancelPendingPurchase();
                      },
                child: const Text('Hủy yêu cầu mua / gia hạn'),
              ),
            if (state.selectedRecord != null)
              RecordCard(
                title: 'Chi tiết biên nhận',
                children: [
                  RecordFacts(
                    row: state.selectedRecord!,
                    fields: const {'receiptNumber': 'Số biên nhận', 'issuedAt': 'Ngày phát hành'},
                  ),
                  TextButton(
                    onPressed: state.busy || state.loading ? null : cubit.closeRecord,
                    child: const Text('Đóng chi tiết'),
                  ),
                ],
              ),
            RecordCard(
              title: 'Lịch sử giao dịch',
              children: [
                if (state.transactions.isEmpty) const Text('Chưa có giao dịch.'),
                for (final row in state.transactions) ...[
                  RecordFacts(
                    row: row,
                    fields: const {
                      'transactionType': 'Loại',
                      'amount': 'Số tiền',
                      'status': 'Trạng thái',
                      'occurredAt': 'Thời điểm',
                    },
                  ),
                ],
                if (state.page * 20 < state.total)
                  TextButton(
                    onPressed: state.busy ? null : cubit.more,
                    child: const Text('Tải thêm giao dịch'),
                  ),
              ],
            ),
            RecordCard(
              title: 'Biên nhận',
              children: [
                if (state.receipts.isEmpty) const Text('Chưa có biên nhận.'),
                for (final row in state.receipts) ...[
                  RecordFacts(
                    row: row,
                    fields: const {'receiptNumber': 'Số biên nhận', 'issuedAt': 'Ngày phát hành'},
                  ),
                  TextButton(
                    onPressed: state.busy || state.loading
                        ? null
                        : () => cubit.inspectReceipt(textOf(row, 'receiptId')),
                    child: const Text('Xem biên nhận'),
                  ),
                ],
                const Text('Biên nhận hiện có thông tin xác nhận thanh toán; chưa hỗ trợ tải tệp.'),
              ],
            ),
          ],
        ),
      );
    },
  );
}

/// Navy summary of the invoice: what is still due, against the total and what has been paid.
class _AmountHero extends StatelessWidget {
  const _AmountHero({required this.invoice});
  final Json invoice;

  @override
  Widget build(BuildContext context) {
    String money(String key) => invoice[key] == null ? '—' : factValue(key, invoice[key]);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: AppColors.heroGradient,
          ),
          borderRadius: const BorderRadius.all(Radius.circular(24)),
          boxShadow: [AppColors.overlayShadow],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CÒN PHẢI THANH TOÁN',
                style: AppTypography.eyebrow.copyWith(color: AppColors.accentOnDark),
              ),
              const SizedBox(height: 8),
              Text(
                money('remainingAmount'),
                style: AppTypography.brandTitle.copyWith(
                  color: AppColors.textInverse,
                  fontSize: 32,
                ),
              ),
              const SizedBox(height: 16),
              Divider(height: 1, color: AppColors.inverseBorder),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _HeroFigure(label: 'Tổng phí', value: money('totalAmount')),
                  ),
                  Expanded(
                    child: _HeroFigure(label: 'Đã trả', value: money('paidAmount')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroFigure extends StatelessWidget {
  const _HeroFigure({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppTypography.caption.copyWith(color: AppColors.textInverseMuted)),
      const SizedBox(height: 2),
      Text(value, style: AppTypography.bodySemiBold.copyWith(color: AppColors.textInverse)),
    ],
  );
}
