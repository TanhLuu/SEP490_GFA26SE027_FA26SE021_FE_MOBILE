import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/inline_alert.dart';
import '../../domain/payment_repository.dart';
import 'invoice_card_header.dart';

/// The association's statement that it paid a cancelled event fee back outside BizConnect, with the bank
/// reference to check against the company's statement. A company that did not receive it tells the
/// association through support; BizConnect moves no money and does not decide who is right.
class ExternalRefundNotice extends StatelessWidget {
  const ExternalRefundNotice({super.key, required this.invoice});
  final InvoiceRecord invoice;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 12),
      InlineAlert(
        message:
            'Hiệp hội báo đã hoàn phí ngày ${refundDate(invoice.refundedOn ?? '')}, '
            'mã giao dịch ${invoice.refundNote ?? '—'}. BizConnect không chuyển tiền; '
            'hãy đối chiếu mã này với sao kê ngân hàng.',
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () => context.push(
            Uri(path: '/support', queryParameters: {'associationId': invoice.tenantId}).toString(),
          ),
          child: const Text('Báo chưa nhận được tiền'),
        ),
      ),
    ],
  );
}
