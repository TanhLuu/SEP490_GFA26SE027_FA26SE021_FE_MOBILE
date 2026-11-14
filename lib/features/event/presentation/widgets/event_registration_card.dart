import 'package:bizconnect_mobile/features/payment/domain/payment_repository.dart';
import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_alert.dart';

import '../../../community/domain/community_messages.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import 'package:bizconnect_mobile/features/auth/auth_api.dart';
import 'package:bizconnect_mobile/features/membership/membership_api.dart';

import '../../domain/event_repository.dart';
import '../../domain/event_models.dart';
import '../bloc/event_detail_bloc.dart';
import '../bloc/event_fee_payment_bloc.dart';
import '../bloc/venue_check_in_bloc.dart';

import '../pages/event_pages_helpers.dart';
import 'event_fee_payment_section.dart';
import 'event_venue_scan_section.dart';
part 'event_registration_status.dart';
part 'event_registration_pending_fee.dart';

class EventRegistrationCard extends StatelessWidget {
  const EventRegistrationCard({super.key, required this.state, required this.event});
  final EventDetailState state;
  final EventDetail event;

  Future<void> _cancel(BuildContext context) async {
    final confirmed = await showConfirmSheet(
      context,
      title: 'Hủy đăng ký sự kiện?',
      message: state.registration?.status == RegistrationStatus.pendingPayment
          ? 'Chỉ hủy khi chưa nhận tiền và liên kết thanh toán đã đóng. Nếu đã chuyển tiền, vui lòng liên hệ hiệp hội để được hỗ trợ.'
          : 'Doanh nghiệp sẽ không còn trong danh sách tham dự.',
      confirmLabel: 'Hủy đăng ký',
    );
    if (confirmed && context.mounted) {
      await context.read<EventDetailBloc>().ask(EventDetailCancelRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    final registration = state.registration;
    final now = DateTime.now();
    final children = <Widget>[
      Text('Đăng ký của doanh nghiệp', style: AppTypography.titleMedium),
      const SizedBox(height: AppSpacing.s2),
    ];
    if (registration == null || !registration.active) {
      final open = event.registrationOpenAt(now);
      children.add(
        Text(
          registration == null
              ? 'Doanh nghiệp chưa đăng ký sự kiện này.'
              : 'Đăng ký đã hủy lúc ${when(registration.cancelledAt)}. Có thể đăng ký lại khi sự kiện còn nhận đăng ký.',
        ),
      );
      if (open) {
        if (event.paymentRequired) {
          children.add(
            const InlineAlert(
              message:
                  'Sự kiện có thu phí: sau khi đăng ký, trạng thái là “Chờ thanh toán” cho đến khi hệ thống thanh toán xác nhận.',
            ),
          );
        }
        children.add(Text('Đăng ký bằng nút ở cuối trang.', style: AppTypography.caption));
      } else if (!open) {
        children.add(Text('Sự kiện hiện không nhận đăng ký.', style: AppTypography.caption));
      }
    } else {
      children.add(
        _EventRegistrationStatus(
          state: state,
          event: event,
          registration: registration,
          now: now,
          onCancel: () => _cancel(context),
        ),
      );
    }
    if (state.actionFailure != null) {
      children.add(
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s2),
          child: InlineAlert(
            tone: AlertTone.danger,
            message: communityMessage(state.actionFailure!, eventCopy),
          ),
        ),
      );
    }
    return Card(
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.s3),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      ),
    );
  }
}

class _AttendanceLine extends StatelessWidget {
  const _AttendanceLine({required this.state});

  final EventDetailState state;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s2),
      child: Text(
        state.attendance == null
            ? 'Điểm danh: chưa điểm danh. Tại sự kiện, quét mã QR ban tổ chức chiếu để ghi nhận tham dự.'
            : 'Điểm danh: đã điểm danh lúc ${when(state.attendance!.checkedInAt)} (${eventMethodLabels[state.attendance!.method] ?? state.attendance!.method}).',
      ),
    );
  }
}

class _VenueCheckIn extends StatelessWidget {
  const _VenueCheckIn({required this.registration, required this.bloc, required this.event});

  final EventRegistration registration;
  final EventDetailBloc bloc;
  final EventDetail event;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      key: ValueKey('venue-${registration.registrationId}'),
      create: (_) => VenueCheckInBloc(
        context.read<EventRepository>(),
        bloc.tenantId,
        event.eventId,
        onCheckedIn: () => bloc.ask(EventDetailLoadRequested()),
      ),
      child: const EventVenueScanSection(),
    );
  }
}

class _FeePayment extends StatelessWidget {
  const _FeePayment({required this.invoiceId, required this.payments, required this.bloc});

  final String invoiceId;
  final PaymentRepository payments;
  final EventDetailBloc bloc;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      key: ValueKey('fee-$invoiceId'),
      create: (_) => EventFeePaymentBloc(
        payments,
        context.read<AuthBloc>().state.account!.id,
        ownerCompanyId(context),
        invoiceId,
        onPaid: () => bloc.ask(EventDetailLoadRequested()),
      )..add(const EventFeePaymentStartRequested()),
      child: const EventFeePaymentSection(),
    );
  }
}
