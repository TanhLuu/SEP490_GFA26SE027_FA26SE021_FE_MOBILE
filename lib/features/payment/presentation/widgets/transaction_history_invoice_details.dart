import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_typography.dart';
import '../../domain/payment_repository.dart';

import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/record_widgets.dart';

import '../bloc/invoice_history_bloc.dart';
import '../bloc/invoice_details_bloc.dart';
import 'continue_invoice_payment.dart';
import 'payos_facts.dart';
import 'transaction_history_helpers.dart';

/// Checkout summary and every payment attempt of an invoice.
class TransactionHistoryInvoiceDetails extends StatefulWidget {
  const TransactionHistoryInvoiceDetails({
    super.key,
    required this.invoiceId,
    required this.companyId,
  });
  final String invoiceId;
  final String companyId;

  @override
  State<TransactionHistoryInvoiceDetails> createState() => _InvoiceDetailsState();
}

class _InvoiceDetailsState extends State<TransactionHistoryInvoiceDetails> {
  late final InvoiceDetailsBloc _details;

  @override
  void initState() {
    super.initState();
    _details = InvoiceDetailsBloc(
      context.read<PaymentRepository>(),
      widget.companyId,
      widget.invoiceId,
    )..add(InvoiceDetailsLoadRequested());
  }

  @override
  void dispose() {
    _details.close();
    super.dispose();
  }

  Future<void> _reload() async {
    await _details.ask(InvoiceDetailsLoadRequested());
    if (mounted) await context.read<InvoiceHistoryBloc>().ask(InvoiceHistoryLoadRequested());
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<InvoiceDetailsBloc, InvoiceDetailsState>(
    bloc: _details,
    builder: (context, data) {
      if (data.loading && data.summary == null) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: LinearProgressIndicator(),
        );
      }
      if (data.summary == null) {
        return InlineAlert(
          tone: AlertTone.danger,
          message: 'Không tải được chi tiết hóa đơn.',
          action: Align(
            alignment: Alignment.centerLeft,
            child: TextButton(onPressed: _reload, child: const Text('Thử lại')),
          ),
        );
      }
      final summary = data.summary!;
      return _InvoiceDetailsBody(
        summary: summary,
        invoiceId: widget.invoiceId,
        companyId: widget.companyId,
        data: data,
        reload: _reload,
      );
    },
  );
}

class _InvoiceDetailsBody extends StatelessWidget {
  const _InvoiceDetailsBody({
    required this.summary,
    required this.invoiceId,
    required this.companyId,
    required this.data,
    required this.reload,
  });

  final InvoiceRecord summary;
  final String invoiceId;
  final String companyId;
  final InvoiceDetailsState data;
  final Future<void> Function() reload;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 24),
        if (data.loading) const LinearProgressIndicator(),
        if (data.failure != null)
          const InlineAlert(
            tone: AlertTone.danger,
            message: 'Chưa tải được dữ liệu mới. Nội dung trước đó vẫn được giữ.',
          ),
        if (data.synchronizationFailure != null)
          const InlineAlert(
            tone: AlertTone.warning,
            message:
                'Chưa đối chiếu được một số lần thanh toán với PayOS. Hãy cập nhật lại để kiểm tra trạng thái mới nhất.',
          ),
        TextButton(
          onPressed: data.loading ? null : reload,
          child: const Text('Cập nhật và đối chiếu PayOS'),
        ),
        _InvoiceFacts(summary: summary),
        const SizedBox(height: 12),
        if (summary.status == 'ISSUED' &&
            (summary.remainingAmount ?? 0) > 0 &&
            (summary.paidAmount ?? 0) == 0)
          ContinueInvoicePayment(
            invoiceId: invoiceId,
            companyId: companyId,
            onUpdated: () {
              reload();
            },
          ),
        Text('Các lần thanh toán', style: AppTypography.bodySemiBold),
        if (data.attempts.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('Chưa mở lần thanh toán nào.', style: AppTypography.bodyMedium),
          ),
        for (final attempt in data.attempts) _PaymentAttemptLine(attempt: attempt),
        if (data.attempts.any((item) => item.status == 'SUCCEEDED')) ...[
          const SizedBox(height: 12),
          Text('Biên nhận', style: AppTypography.bodySemiBold),
          if (data.receipt == null)
            Text('Biên nhận đang được phát hành.', style: AppTypography.bodyMedium)
          else
            RecordFacts(
              row: {
                ...data.receipt!.displayValues,
                'issuedAt': transactionHistoryWhen(data.receipt!.issuedAt),
              },
              fields: const {
                'receiptNumber': 'Số biên nhận',
                'issuedAt': 'Ngày phát hành',
                'paymentTransactionId': 'Mã giao dịch',
              },
            ),
          Text(
            'Biên nhận nội bộ do hệ thống tự phát hành, không phải hóa đơn GTGT.',
            style: AppTypography.bodyMedium,
          ),
        ],
      ],
    );
  }
}

class _InvoiceFacts extends StatelessWidget {
  const _InvoiceFacts({required this.summary});

  final InvoiceRecord summary;

  @override
  Widget build(BuildContext context) {
    return RecordFacts(
      row: {
        ...summary.displayValues,
        'status': statusLabel(summary.status),
        'dueAt': transactionHistoryWhen(summary.dueAt),
      },
      fields: const {
        'status': 'Trạng thái hóa đơn',
        'totalAmount': 'Tổng tiền',
        'discountAmount': 'Giảm giá',
        'discountDescription': 'Ưu đãi',
        'paidAmount': 'Đã thanh toán',
        'remainingAmount': 'Còn lại',
        'dueAt': 'Hạn thanh toán',
      },
    );
  }
}

class _PaymentAttemptLine extends StatelessWidget {
  const _PaymentAttemptLine({required this.attempt});

  final PaymentIntent attempt;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${transactionHistoryWhen(attempt.createdAt)} · ${factValue('amount', attempt.amount)}',
            style: AppTypography.bodyMedium,
          ),
          StatusBadge(
            label: statusLabel(attempt.status ?? ''),
            tone: statusToneOf(attempt.status ?? ''),
          ),
          PayOsFacts(status: PaymentStatus(intent: attempt)),
        ],
      ),
    );
  }
}
