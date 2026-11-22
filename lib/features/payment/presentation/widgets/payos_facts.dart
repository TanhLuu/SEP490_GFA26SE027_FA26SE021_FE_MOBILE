import '../../../../core/utils/date_format.dart';
import 'package:flutter/material.dart';
import '../../../../app/theme/app_typography.dart';
import '../../domain/payment_repository.dart';
import '../../../../core/widgets/record_widgets.dart';

class PayOsFacts extends StatelessWidget {
  const PayOsFacts({super.key, required this.status});
  final PaymentStatus status;
  String _time(Object? value) => formatVietnamIso(DateTime.tryParse(value?.toString() ?? ''));

  @override
  Widget build(BuildContext context) {
    final intent = status.intent;
    final invoice = status.invoice;
    final details = intent.providerDetails;
    if (intent.providerReference == null && invoice.invoiceNumber == null) {
      return const SizedBox.shrink();
    }
    final facts = <String, String>{
      if (intent.providerAmountPaid != null) 'PayOS đã nhận': '${intent.providerAmountPaid} đ',
      if (invoice.invoiceNumber != null) 'Mã hóa đơn': invoice.invoiceNumber.toString(),
      if (intent.providerReference != null) 'Mã đơn PayOS': intent.providerReference.toString(),
      if (details.paymentLinkId != null) 'Mã link PayOS': details.paymentLinkId.toString(),
      if (details.description != null) 'Nội dung chuyển tiền': details.description.toString(),
      if (details.createdAt != null) 'Tạo link trên PayOS': _time(details.createdAt),
      if (intent.expiresAt != null) 'Hạn thanh toán': _time(intent.expiresAt),
      if (details.cancelledAt != null) 'Hủy trên PayOS': _time(details.cancelledAt),
      if (intent.providerSyncedAt != null) 'Đồng bộ gần nhất': _time(intent.providerSyncedAt),
    };
    // Bank transfers read as one more fact each: the bank reference with amount and time.
    final rows = <String, String>{
      ...facts,
      for (final transfer in details.transactions)
        'Mã ngân hàng ${transfer.reference}':
            '${transfer.amount} đ · ${_time(transfer.occurredAt)}',
    };
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      shape: const Border(),
      collapsedShape: const Border(),
      title: Text('Thông tin đối chiếu PayOS', style: AppTypography.bodySemiBold),
      childrenPadding: const EdgeInsets.only(bottom: 8),
      children: [
        RecordFacts(row: rows, fields: {for (final key in rows.keys) key: key}),
        Align(
          alignment: Alignment.centerLeft,
          child: Text('Thời gian hiển thị theo giờ Việt Nam.', style: AppTypography.caption),
        ),
      ],
    );
  }
}
