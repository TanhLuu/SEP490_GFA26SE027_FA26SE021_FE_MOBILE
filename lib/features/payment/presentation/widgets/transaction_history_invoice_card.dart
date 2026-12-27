import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../domain/payment_repository.dart';
import '../bloc/invoice_history_bloc.dart';

import '../../../../core/utils/reference_code.dart';
import '../../../../core/widgets/record_widgets.dart';

import 'external_refund_notice.dart';
import 'transaction_history_invoice_details.dart';
import 'transaction_history_helpers.dart';
import 'invoice_card_header.dart';

class TransactionHistoryInvoiceCard extends StatefulWidget {
  const TransactionHistoryInvoiceCard({super.key, required this.invoice, required this.companyId});
  final InvoiceRecord invoice;
  final String companyId;

  @override
  State<TransactionHistoryInvoiceCard> createState() => _InvoiceCardState();
}

class _InvoiceCardState extends State<TransactionHistoryInvoiceCard> {
  /// The checkout summary and payment attempts open in a sheet over the list, not under the row.
  void _open(BuildContext context, String title, String amount) {
    final invoice = widget.invoice;
    // The sheet opens above this page, so it is given the list to refresh after a payment.
    final history = context.read<InvoiceHistoryBloc>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheet) => BlocProvider.value(
        value: history,
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: .7,
          minChildSize: .4,
          maxChildSize: .95,
          builder: (context, scroll) => ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            children: [
              Text(title, style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(
                amount,
                style: AppTypography.brandTitle.copyWith(
                  fontSize: 30,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                (invoice.invoiceNumber ?? '').isEmpty
                    ? 'Hóa đơn'
                    : shortReference(invoice.invoiceNumber!),
                style: AppTypography.caption,
              ),
              const SizedBox(height: 16),
              TransactionHistoryInvoiceDetails(
                key: ValueKey('${invoice.invoiceId}:${invoice.status}'),
                invoiceId: invoice.invoiceId,
                companyId: widget.companyId,
              ),
              if (invoice.refundedOn != null) ExternalRefundNotice(invoice: invoice),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final invoice = widget.invoice;
    final paid = invoice.status == 'PAID';
    final when = transactionHistoryWhen(paid ? invoice.paidAt : invoice.issuedAt);
    final status = invoice.status;
    final number = shortReference(invoice.invoiceNumber ?? '');
    final title =
        '${invoice.sourceType == 'EVENT_FEE' ? 'Phí sự kiện' : 'Phí hội viên'} · ${invoice.tenantName}';
    final amount = factValue('totalAmount', invoice.totalAmount);
    // Design D: one row per invoice (what, for whom, status and time; the amount on the right);
    // tapping it opens the checkout summary and payment attempts in a sheet.
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            child: InkWell(
              onTap: () => _open(context, title, amount),
              child: InvoiceCardHeader(
                invoice: invoice,
                status: status,
                paid: paid,
                when: when,
                number: number,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
