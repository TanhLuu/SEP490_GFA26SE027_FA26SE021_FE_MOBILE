import 'package:flutter/material.dart';

import '../../../../app/theme/app_typography.dart';
import '../../domain/payment_repository.dart';

import '../../../../core/widgets/record_widgets.dart';

import '../../../../core/utils/date_format.dart';

import '../bloc/payment_cubit.dart';

class MembershipPaymentViewPaymentViewContent extends StatelessWidget {
  const MembershipPaymentViewPaymentViewContent({
    super.key,
    required this.operation,
    required this.amount,
    required this.invoice,
    required this.state,
  });

  final String? operation;
  final num amount;
  final InvoiceRecord invoice;

  final PaymentState state;

  @override
  Widget build(BuildContext context) {
    final operation = this.operation;
    final amount = this.amount;
    final invoice = this.invoice;
    final state = this.state;
    return RecordCard(
      title: (state.package?.name ?? '').isEmpty ? 'Gói hội viên' : state.package!.name,
      children: [
        Text(
          operation == 'CHANGE_PLAN'
              ? 'Đổi gói ngay sau thanh toán'
              : operation == 'RENEW'
              ? 'Gia hạn kỳ tiếp theo'
              : 'Đăng ký gói hội viên',
        ),
        Text(
          formatMoney(amount, currency: 'đ'),
          style: AppTypography.brandTitle.copyWith(
            fontSize: 38,
            fontWeight: FontWeight.w600,
            letterSpacing: -1.2,
          ),
        ),
        if (state.package?.billingCycle != null)
          Text(state.package!.billingCycle == 'YEARLY' ? 'Chu kỳ 1 năm' : 'Chu kỳ 1 tháng'),
        if ((invoice.discountAmount ?? 0) > 0)
          Text('Đã giảm ${formatMoney(invoice.discountAmount!, currency: 'đ')}'),
        RecordFacts(row: invoice.displayValues, fields: const {'dueAt': 'Hạn thanh toán'}),
      ],
    );
  }
}
