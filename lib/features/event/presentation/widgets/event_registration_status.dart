part of 'event_registration_card.dart';

class _EventRegistrationStatus extends StatelessWidget {
  const _EventRegistrationStatus({
    required this.state,
    required this.event,
    required this.registration,
    required this.now,
    required this.onCancel,
  });
  final EventDetailState state;
  final EventDetail event;
  final EventRegistration registration;
  final DateTime now;
  final VoidCallback onCancel;
  @override
  Widget build(BuildContext context) {
    final bloc = context.read<EventDetailBloc>();
    final children = <Widget>[];
    children
      ..add(StatusChip(eventRegistrationLabels[registration.status]!))
      ..add(Text('Đăng ký lúc ${when(registration.registeredAt)}', style: AppTypography.caption));
    if (registration.status == RegistrationStatus.pendingPayment) {
      children.add(_EventRegistrationPendingFee(registration: registration, bloc: bloc));
    }
    if (registration.status == RegistrationStatus.waitlisted) {
      children.add(
        const InlineAlert(message: 'Sự kiện đã đủ chỗ. Doanh nghiệp đang trong danh sách chờ.'),
      );
    }
    if (registration.status == RegistrationStatus.confirmed) {
      children.add(_AttendanceLine(state: state, event: event, now: now));
      // Only a confirmed registration within the check-in window can open the venue scanner. It
      // stays after attendance is recorded, so the scan result (MSG51) remains visible and a
      // second scan reports the earlier check-in (MSG52).
      if (registration.checkInEligibleFor(event, now)) {
        children.add(_VenueCheckIn(registration: registration, bloc: bloc, event: event));
      } else if (state.attendance == null && now.isBefore(event.startsAt)) {
        children.add(
          Text(
            'Điểm danh mở từ ${when(event.startsAt)} đến ${when(event.endsAt)}.',
            style: AppTypography.caption,
          ),
        );
      }
    }
    if (event.paymentRequired && registration.status == RegistrationStatus.confirmed) {
      children.add(
        const InlineAlert(
          message: 'Đăng ký đã thanh toán. Nếu cần hủy, vui lòng liên hệ hiệp hội để được hỗ trợ.',
        ),
      );
    }
    if (registration.cancellableFor(event, now)) {
      children.add(
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s3),
          child: OutlinedButton(
            onPressed: state.busy ? null : onCancel,
            child: const Text('Hủy đăng ký'),
          ),
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  }
}
