import '../../../membership/presentation/workflow_messages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../membership/data/membership_repository.dart';
import '../../../membership/presentation/bloc/membership_cubits.dart';
import '../../../membership/presentation/pages/membership_page.dart';
import '../../data/payment_repository.dart';
import '../bloc/payment_cubit.dart';

class PaymentsPage extends StatelessWidget {
  const PaymentsPage({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        MembershipListCubit(context.read<MembershipRepository>(), ownerCompanyId(context))..load(),
    child: BlocBuilder<MembershipListCubit, MembershipListState>(
      builder: (context, state) {
        final cubit = context.read<MembershipListCubit>();
        return Scaffold(
          appBar: AppBar(title: const Text('Thanh toán')),
          body: RefreshIndicator(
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
                    title: 'Hiệp hội ${textOf(member, 'tenantId')}',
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
    if (state == AppLifecycleState.resumed) context.read<PaymentCubit>().load();
  }

  Future<void> _open(String payUrl) async {
    final uri = Uri.tryParse(payUrl);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
      setState(() => _launchError = 'Đường dẫn thanh toán chưa hợp lệ.');
      return;
    }
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
        setState(() => _launchError = 'Không thể mở ứng dụng thanh toán.');
      }
    } catch (_) {
      if (mounted) setState(() => _launchError = 'Không thể mở ứng dụng thanh toán.');
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<PaymentCubit, PaymentState>(
    builder: (context, state) {
      final cubit = context.read<PaymentCubit>();
      return Scaffold(
        appBar: AppBar(title: const Text('Khoản phí hội viên')),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            if (state.loading || state.busy) const LinearProgressIndicator(),
            if (state.failure != null)
              RecordError(
                failure: state.failure!,
                reload: cubit.load,
                message: workflowFailure(state.failure!),
              ),
            if (_launchError != null) InlineAlert(tone: AlertTone.danger, message: _launchError!),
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
            if (state.canLaunch)
              FilledButton(
                onPressed: () => cubit.launch(),
                child: const Text('Thanh toán khoản phí'),
              ),
            if (state.payUrl != null &&
                state.status != null &&
                const [
                  'CREATED',
                  'PENDING',
                ].contains(jsonObject(state.status!['intent'])['status']))
              FilledButton(
                onPressed: state.busy ? null : () => _open(state.payUrl!),
                child: const Text('Mở cổng thanh toán'),
              ),
            if (state.attempt != null && state.attempt!['paymentIntentId'] == null) ...[
              const Text(
                'Giao dịch chưa xác nhận. Khôi phục cùng mã yêu cầu đã lưu; không tạo khoản thu mới.',
              ),
              OutlinedButton(
                onPressed: state.busy || state.loading ? null : () => cubit.launch(recover: true),
                child: const Text('Khôi phục giao dịch'),
              ),
            ],
            if (state.attempt?['paymentIntentId'] != null)
              OutlinedButton(
                onPressed: state.busy || state.loading ? null : cubit.refresh,
                child: const Text('Kiểm tra với nhà cung cấp'),
              ),
            OutlinedButton(
              onPressed: state.busy ? null : cubit.load,
              child: const Text('Tải lại trạng thái hệ thống'),
            ),
            if (state.selectedRecord != null)
              RecordCard(
                title: state.recordKind == 'receipt' ? 'Chi tiết biên nhận' : 'Chi tiết hoàn tiền',
                children: [
                  RecordFacts(
                    row: state.selectedRecord!,
                    fields: state.recordKind == 'receipt'
                        ? const {
                            'receiptNumber': 'Số biên nhận',
                            'invoiceId': 'Hóa đơn',
                            'paymentTransactionId': 'Giao dịch',
                            'issuedAt': 'Phát hành',
                          }
                        : const {
                            'refundId': 'Mã hoàn tiền',
                            'invoiceId': 'Hóa đơn',
                            'originalTransactionId': 'Giao dịch gốc',
                            'amount': 'Số tiền',
                            'reason': 'Lý do',
                            'status': 'Trạng thái',
                            'requestedAt': 'Ngày yêu cầu',
                            'completedAt': 'Hoàn tất',
                          },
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
                      'paymentTransactionId': 'Mã giao dịch',
                      'transactionType': 'Loại',
                      'amount': 'Số tiền',
                      'status': 'Trạng thái',
                      'occurredAt': 'Thời điểm',
                    },
                  ),
                  if (cubit.canIssueReceipt(row))
                    OutlinedButton(
                      onPressed: state.busy || state.loading || state.failure != null
                          ? null
                          : () => cubit.issueReceipt(row),
                      child: const Text('Phát hành biên nhận'),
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
                    fields: const {
                      'receiptNumber': 'Số biên nhận',
                      'issuedAt': 'Ngày phát hành',
                      'objectKey': 'Tham chiếu lưu trữ',
                    },
                  ),
                  TextButton(
                    onPressed: state.busy || state.loading
                        ? null
                        : () => cubit.inspectRecord(textOf(row, 'receiptId'), receipt: true),
                    child: const Text('Xem biên nhận'),
                  ),
                ],
                const Text('Biên nhận hiện có thông tin xác nhận thanh toán; chưa hỗ trợ tải tệp.'),
              ],
            ),
            RecordCard(
              title: 'Hoàn tiền',
              children: [
                if (state.refunds.isEmpty) const Text('Chưa có hoàn tiền.'),
                for (final row in state.refunds) ...[
                  RecordFacts(
                    row: row,
                    fields: const {
                      'amount': 'Số tiền',
                      'reason': 'Lý do',
                      'status': 'Trạng thái',
                      'requestedAt': 'Ngày yêu cầu',
                      'completedAt': 'Hoàn tất',
                    },
                  ),
                  TextButton(
                    onPressed: state.busy || state.loading
                        ? null
                        : () => cubit.inspectRecord(textOf(row, 'refundId'), receipt: false),
                    child: const Text('Xem chi tiết hoàn tiền'),
                  ),
                ],
                const Text(
                  'Trạng thái hoàn tiền và trạng thái hội viên được hiển thị độc lập theo hệ thống.',
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}
