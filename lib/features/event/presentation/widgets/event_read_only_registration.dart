import '../../../../core/utils/reference_code.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/widgets/inline_alert.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';

import '../../domain/event_models.dart';
import '../pages/event_pages_helpers.dart';

/// The company's registration while the association is suspended or closed: what it registered, what it
/// paid and what was paid back, without any action.
class EventReadOnlyRegistration extends StatelessWidget {
  const EventReadOnlyRegistration({
    super.key,
    required this.event,
    required this.registration,
    this.attendance,
  });
  final EventDetail event;
  final EventRegistration registration;
  final AttendanceRecord? attendance;

  @override
  Widget build(BuildContext context) {
    final cancelledAt = registration.cancelledAt;
    final checkedIn = attendance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatusChip(eventRegistrationLabels[registration.status]!),
        Text('Đăng ký lúc ${when(registration.registeredAt)}', style: AppTypography.caption),
        if (cancelledAt != null) Text('Hủy lúc ${when(cancelledAt)}', style: AppTypography.caption),
        if (checkedIn != null)
          Text('Đã điểm danh lúc ${when(checkedIn.checkedInAt)}', style: AppTypography.caption),
        if (event.paymentRequired)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s2),
            child: InlineAlert(message: _feeText),
          ),
      ],
    );
  }

  String get _feeText {
    final payment = registration.payment;
    if (payment == null) {
      return registration.status == RegistrationStatus.pendingPayment
          ? 'Chưa thanh toán. Không thể thanh toán khi hiệp hội ngừng hoạt động.'
          : 'Hệ thống không ghi nhận khoản phí nào đã thanh toán.';
    }
    final paid =
        'Đã thanh toán ${formatMoney(payment.paidAmount)}, hóa đơn ${shortReference(payment.invoiceNumber)}.';
    final refund = payment.refund;
    if (refund != null) {
      return '$paid Hiệp hội báo đã hoàn phí ngày ${_day(refund.refundedOn)}, mã giao dịch '
          '${refund.note ?? '—'}. BizConnect không chuyển tiền; hãy đối chiếu mã này với sao kê ngân hàng.';
    }
    return event.status == 'CANCELLED'
        ? '$paid Hiệp hội chưa ghi nhận hoàn phí (hiệp hội tự chuyển khoản bên ngoài).'
        : paid;
  }

  static String _day(String value) => value.split('-').reversed.join('/');
}
