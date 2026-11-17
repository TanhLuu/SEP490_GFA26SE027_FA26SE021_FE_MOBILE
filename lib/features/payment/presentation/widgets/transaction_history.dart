export 'transaction_history_helpers.dart';
export 'transaction_history_invoice_card.dart';
export 'invoice_card_header.dart';
export 'transaction_history_invoice_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/record_widgets.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart'
    show FilterPillRow, ParticipationViewFilter;

import '../bloc/invoice_history_bloc.dart';

import 'transaction_history_helpers.dart';
import 'transaction_history_invoice_card.dart';

/// Invoice history of the Company, as `/business/payments` on BizConnect Web: membership and
/// event fees, also after leaving an association.
class TransactionHistory extends StatelessWidget {
  const TransactionHistory({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<InvoiceHistoryBloc, InvoiceHistoryState>(
    builder: (context, state) {
      final bloc = context.read<InvoiceHistoryBloc>();
      return RefreshIndicator(
        onRefresh: () => bloc.ask(InvoiceHistoryLoadRequested()),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Text(
              'Xem các đơn thanh toán phí hội viên và sự kiện, kể cả khi bạn đã rời hiệp hội.',
              style: AppTypography.bodyMedium.copyWith(fontSize: 14),
            ),
            const SizedBox(height: 12),
            FilterPillRow(
              children: [
                ParticipationViewFilter(
                  label: 'Trạng thái',
                  options: transactionHistoryStatuses,
                  value: state.status,
                  standalone: false,
                  onChanged: (value) => bloc.add(InvoiceHistoryFilterRequested(status: value)),
                ),
                ParticipationViewFilter(
                  label: 'Loại giao dịch',
                  options: transactionHistoryTypes,
                  value: state.sourceType,
                  standalone: false,
                  onChanged: (value) => bloc.add(InvoiceHistoryFilterRequested(sourceType: value)),
                ),
              ],
            ),
            if (state.loading && state.items.isEmpty) const LinearProgressIndicator(),
            if (state.failure != null)
              RecordError(
                failure: state.failure!,
                reload: () => bloc.add(InvoiceHistoryLoadRequested()),
              ),
            if (state.loaded && !state.loading && state.items.isEmpty && state.failure == null)
              const InlineAlert(message: 'Chưa có đơn thanh toán phù hợp.'),
            for (final invoice in state.items)
              TransactionHistoryInvoiceCard(
                key: ValueKey(invoice.invoiceId),
                invoice: invoice,
                companyId: bloc.companyId!,
              ),
            if (state.hasMore)
              TextButton(
                onPressed: state.loading
                    ? null
                    : () => bloc.add(InvoiceHistoryLoadRequested(more: true)),
                child: const Text('Tải thêm'),
              ),
          ],
        ),
      );
    },
  );
}
