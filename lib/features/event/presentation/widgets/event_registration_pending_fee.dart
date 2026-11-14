part of 'event_registration_card.dart';

class _EventRegistrationPendingFee extends StatelessWidget {
  const _EventRegistrationPendingFee({required this.registration, required this.cubit});
  final EventRegistration registration;
  final EventDetailCubit cubit;
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final children = <Widget>[];
    children.add(
      const InlineAlert(
        tone: AlertTone.warning,
        message:
            'Chờ thanh toán: chỗ của doanh nghiệp đang được giữ. Đăng ký chỉ được xác nhận khi hệ thống thanh toán ghi nhận khoản phí.',
      ),
    );
    if (registration.holdExpiresAt != null) {
      children.add(Text('Giữ chỗ đến ${when(registration.holdExpiresAt)}.'));
    }
    final payments = eventPaymentRepository(context);
    final invoiceId = registration.billingInvoiceId;
    if (invoiceId == null) {
      children.add(
        Text(
          'Hệ thống đang chuẩn bị hóa đơn phí tham dự. Phần thanh toán sẽ tự hiện khi sẵn sàng.',
          style: AppTypography.caption,
        ),
      );
    } else if (payments != null) {
      children.add(
        _EventRegistrationCardContent(invoiceId: invoiceId, payments: payments, cubit: cubit),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  }
}
