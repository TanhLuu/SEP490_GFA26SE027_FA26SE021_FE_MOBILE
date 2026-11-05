import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../data/payment_repository.dart';
import '../bloc/invoice_history_cubit.dart';
import '../bloc/invoice_details_cubit.dart';
import 'continue_invoice_payment.dart';
import 'payos_facts.dart';

const _statuses = {
  '': 'Tất cả trạng thái',
  'PAID': 'Đã thanh toán',
  'ISSUED': 'Chờ thanh toán',
  'VOID': 'Đã hủy',
};
const _types = {
  '': 'Tất cả giao dịch',
  'MEMBERSHIP_FEE': 'Phí hội viên',
  'EVENT_FEE': 'Phí sự kiện',
};

String _when(Json row, String key) => formatDateTime(DateTime.tryParse(textOf(row, key))) ?? '';

/// Invoice history of the Company, as `/business/payments` on BizConnect Web: membership and
/// event fees, also after leaving an association.
class TransactionHistory extends StatelessWidget {
  const TransactionHistory({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<InvoiceHistoryCubit, InvoiceHistoryState>(
    builder: (context, state) {
      final cubit = context.read<InvoiceHistoryCubit>();
      return RefreshIndicator(
        onRefresh: cubit.load,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            Text(
              'Xem các đơn thanh toán phí hội viên và sự kiện, kể cả khi bạn đã rời hiệp hội.',
              style: AppTypography.bodyMedium,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _Filter(
                    label: 'Trạng thái',
                    options: _statuses,
                    value: state.status,
                    onChanged: (value) => cubit.filter(status: value),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Filter(
                    label: 'Loại giao dịch',
                    options: _types,
                    value: state.sourceType,
                    onChanged: (value) => cubit.filter(sourceType: value),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (state.loading && state.items.isEmpty) const LinearProgressIndicator(),
            if (state.failure != null) RecordError(failure: state.failure!, reload: cubit.load),
            if (state.loaded && !state.loading && state.items.isEmpty && state.failure == null)
              const InlineAlert(message: 'Chưa có đơn thanh toán phù hợp.'),
            for (final invoice in state.items)
              _InvoiceCard(
                key: ValueKey(textOf(invoice, 'invoiceId')),
                invoice: invoice,
                companyId: cubit.companyId!,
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
  );
}

class _Filter extends StatelessWidget {
  const _Filter({
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final Map<String, String> options;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    itemHeight: null,
    isDense: MediaQuery.textScalerOf(context).scale(14) <= 18,
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final entry in options.entries)
        DropdownMenuItem(
          value: entry.key,
          child: Text(entry.value, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: (selected) {
      if (selected != null && selected != value) onChanged(selected);
    },
  );
}

class _InvoiceCard extends StatefulWidget {
  const _InvoiceCard({super.key, required this.invoice, required this.companyId});
  final Json invoice;
  final String companyId;

  @override
  State<_InvoiceCard> createState() => _InvoiceCardState();
}

class _InvoiceCardState extends State<_InvoiceCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final invoice = widget.invoice;
    final paid = textOf(invoice, 'status') == 'PAID';
    final when = _when(invoice, paid ? 'paidAt' : 'issuedAt');
    return RecordCard(
      title: textOf(invoice, 'invoiceNumber').isEmpty
          ? 'Hóa đơn'
          : textOf(invoice, 'invoiceNumber'),
      subtitle:
          '${textOf(invoice, 'sourceType') == 'EVENT_FEE' ? 'Phí sự kiện' : 'Phí hội viên'} · ${textOf(invoice, 'tenantName')}',
      status: textOf(invoice, 'status'),
      children: [
        Text(
          factValue('totalAmount', invoice['totalAmount']),
          style: AppTypography.titleLarge.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Text(
          '${paid ? 'Thanh toán lúc' : 'Phát hành lúc'} ${when.isEmpty ? 'chưa có thông tin' : when}',
          style: AppTypography.caption.copyWith(color: AppColors.textMuted),
        ),
        OutlinedButton(
          onPressed: () => setState(() => _open = !_open),
          child: Text(_open ? 'Thu gọn' : 'Xem chi tiết'),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: _open
              ? _InvoiceDetails(
                  key: ValueKey('${textOf(invoice, 'invoiceId')}:${textOf(invoice, 'status')}'),
                  invoiceId: textOf(invoice, 'invoiceId'),
                  companyId: widget.companyId,
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// Checkout summary, verified transactions and receipts, and every payment attempt of an invoice.
class _InvoiceDetails extends StatefulWidget {
  const _InvoiceDetails({super.key, required this.invoiceId, required this.companyId});
  final String invoiceId;
  final String companyId;

  @override
  State<_InvoiceDetails> createState() => _InvoiceDetailsState();
}

class _InvoiceDetailsState extends State<_InvoiceDetails> {
  late final InvoiceDetailsCubit _details;
  bool _receiptBusy = false;

  @override
  void initState() {
    super.initState();
    _details = InvoiceDetailsCubit(
      context.read<PaymentRepository>(),
      widget.companyId,
      widget.invoiceId,
    )..load();
  }

  @override
  void dispose() {
    _details.close();
    super.dispose();
  }

  Future<void> _receipt(String id) async {
    if (_receiptBusy) return;
    setState(() => _receiptBusy = true);
    try {
      final receipt = await context.read<PaymentRepository>().receipt(widget.companyId, id);
      if (!mounted) return;
      await showModalBottomSheet<void>(
        isScrollControlled: true,
        context: context,
        useSafeArea: true,
        builder: (sheet) => SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Chi tiết biên nhận', style: AppTypography.titleSmall),
              RecordFacts(
                row: {...receipt, 'issuedAt': _when(receipt, 'issuedAt')},
                fields: const {'receiptNumber': 'Số biên nhận', 'issuedAt': 'Ngày phát hành'},
              ),
              TextButton(onPressed: () => Navigator.pop(sheet), child: const Text('Đóng')),
            ],
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không tải được biên nhận. Vui lòng thử lại.')),
        );
      }
    } finally {
      if (mounted) setState(() => _receiptBusy = false);
    }
  }

  Future<void> _reload() async {
    await _details.load();
    if (mounted) await context.read<InvoiceHistoryCubit>().load();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<InvoiceDetailsCubit, InvoiceDetailsState>(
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
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Divider(height: 24),
          if (data.loading || data.loadingMore) const LinearProgressIndicator(),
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
            onPressed: data.loading || data.loadingMore ? null : _reload,
            child: const Text('Cập nhật và đối chiếu PayOS'),
          ),
          RecordFacts(
            row: {
              ...summary,
              'status': statusLabel(textOf(summary, 'status')),
              'dueAt': _when(summary, 'dueAt'),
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
          ),
          const SizedBox(height: 12),
          if (summary['status'] == 'ISSUED' &&
              (summary['remainingAmount'] as num? ?? 0) > 0 &&
              (summary['paidAmount'] as num? ?? 0) == 0)
            ContinueInvoicePayment(
              invoiceId: widget.invoiceId,
              companyId: widget.companyId,
              onUpdated: () {
                _reload();
              },
            ),
          Text('Giao dịch và biên nhận', style: AppTypography.bodySemiBold),
          if (data.transactions.isEmpty && data.receipts.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Chưa có giao dịch được xác minh hoặc biên nhận.',
                style: AppTypography.bodyMedium,
              ),
            ),
          for (final transaction in data.transactions)
            _Line(
              label: _when(transaction, 'occurredAt').isEmpty
                  ? _when(transaction, 'verifiedAt')
                  : _when(transaction, 'occurredAt'),
              value: factValue('amount', transaction['amount']),
            ),
          if (data.hasMore)
            TextButton(
              onPressed: data.loading || data.loadingMore ? null : _details.more,
              child: const Text('Tải thêm giao dịch'),
            ),
          for (final receipt in data.receipts)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Line(
                  label: 'Biên nhận ${textOf(receipt, 'receiptNumber')}',
                  value: _when(receipt, 'issuedAt'),
                ),
                TextButton(
                  onPressed: _receiptBusy ? null : () => _receipt(textOf(receipt, 'receiptId')),
                  child: const Text('Xem biên nhận'),
                ),
              ],
            ),
          const SizedBox(height: 12),
          Text('Các lần thanh toán', style: AppTypography.bodySemiBold),
          if (data.attempts.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('Chưa mở lần thanh toán nào.', style: AppTypography.bodyMedium),
            ),
          for (final attempt in data.attempts)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${_when(attempt, 'createdAt')} · ${factValue('amount', attempt['amount'])}',
                    style: AppTypography.bodyMedium,
                  ),
                  StatusBadge(
                    label: statusLabel(textOf(attempt, 'status')),
                    tone: statusToneOf(textOf(attempt, 'status')),
                  ),
                  PayOsFacts(status: {'intent': attempt}),
                ],
              ),
            ),
        ],
      );
    },
  );
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      children: [
        Expanded(child: Text(label, style: AppTypography.bodyMedium)),
        Text(value, style: AppTypography.bodySemiBold),
      ],
    ),
  );
}
