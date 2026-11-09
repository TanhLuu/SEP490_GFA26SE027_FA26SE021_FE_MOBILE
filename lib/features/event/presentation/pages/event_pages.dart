import '../../../../core/utils/date_format.dart';
import '../../../payment/presentation/widgets/payos_facts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../../core/widgets/qr_scanner.dart';
import '../../../community/domain/community_messages.dart';
import '../../../community/presentation/bloc/community_cubits.dart';
import '../../../community/presentation/community_routes.dart';
import '../../../community/presentation/widgets/community_widgets.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../membership/presentation/pages/membership_page.dart';
import '../../../payment/data/payment_repository.dart';
import '../../data/event_repository.dart';
import '../../domain/event_models.dart';
import '../bloc/event_cubits.dart';
import '../bloc/event_fee_payment_cubit.dart';
import '../bloc/venue_check_in_cubit.dart';
import '../../../../app/router/business_shell.dart';

const _registrationLabels = {
  RegistrationStatus.confirmed: 'Đã xác nhận',
  RegistrationStatus.pendingPayment: 'Chờ thanh toán',
  RegistrationStatus.waitlisted: 'Danh sách chờ',
  RegistrationStatus.cancelled: 'Đã hủy',
};

const _methodLabels = {'QR': 'quét QR', 'MANUAL': 'thủ công', 'OFFLINE': 'đồng bộ ngoại tuyến'};

class EventListPage extends StatefulWidget {
  const EventListPage({super.key});
  @override
  State<EventListPage> createState() => _EventListPageState();
}

class _EventListPageState extends State<EventListPage> {
  String _view = 'upcoming';

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Sự kiện',
    child: (context, association) => BlocProvider(
      key: ValueKey('${association.tenantId}:$_view'),
      create: (_) => PagedCubit<EventSummary>(
        (page) => context.read<EventRepository>().events(association.tenantId, page, view: _view),
      )..refresh(),
      child: Scaffold(
        appBar: businessAppBar(context, AppBar(title: const Text('Sự kiện'))),
        body: PagedListView<EventSummary>(
          copy: eventCopy,
          header: ParticipationViewFilter(
            label: 'Lọc sự kiện',
            value: _view,
            options: const {
              'upcoming': 'Sắp diễn ra',
              'registered': 'Đăng ký của tôi',
              'past': 'Đã kết thúc / hủy',
            },
            onChanged: (value) => setState(() => _view = value),
          ),
          emptyTitle: 'Chưa có sự kiện',
          emptyMessage: 'Sự kiện hiệp hội công bố cho doanh nghiệp sẽ xuất hiện tại đây.',
          itemBuilder: (context, event) => Card(
            child: ListTile(
              title: Text(event.title, style: AppTypography.titleMedium),
              subtitle: Text(
                '${when(event.startsAt)} · ${eventStatusLabels[event.status] ?? event.status}'
                '${event.paymentRequired ? ' · Có thu phí' : ''}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(communityEventPath(event.eventId)),
            ),
          ),
        ),
      ),
    ),
  );
}

class EventDetailPage extends StatelessWidget {
  const EventDetailPage({super.key, required this.eventId});
  final String eventId;

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Sự kiện',
    child: (context, association) => BlocProvider(
      create: (_) =>
          EventDetailCubit(context.read<EventRepository>(), association.tenantId, eventId)..load(),
      child: const _EventDetail(),
    ),
  );
}

class _EventDetail extends StatelessWidget {
  const _EventDetail();

  @override
  Widget build(BuildContext context) => BlocBuilder<EventDetailCubit, EventDetailState>(
    builder: (context, state) {
      final cubit = context.read<EventDetailCubit>();
      final event = state.event;
      return Scaffold(
        appBar: AppBar(title: const Text('Chi tiết sự kiện')),
        body: RefreshIndicator(
          onRefresh: cubit.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
              if (state.loading || state.busy) const LinearProgressIndicator(),
              if (state.failure != null)
                FailureNotice(
                  failure: state.failure!,
                  message: communityMessage(state.failure!, eventCopy),
                  onRetry: cubit.load,
                ),
              if (event != null) ...[
                Text(event.title, style: AppTypography.titleLarge),
                const SizedBox(height: AppSpacing.s3),
                StatusChip(eventStatusLabels[event.status] ?? event.status),
                _RegistrationCard(state: state, event: event),
                _EventFacts(event: event),
              ],
            ],
          ),
        ),
      );
    },
  );
}

class _RegistrationCard extends StatelessWidget {
  const _RegistrationCard({required this.state, required this.event});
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
    if (confirmed && context.mounted) await context.read<EventDetailCubit>().cancel();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<EventDetailCubit>();
    final registration = state.registration;
    final now = DateTime.now();
    final children = <Widget>[
      Text('Đăng ký của doanh nghiệp', style: AppTypography.titleSmall),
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
        children.add(
          LoadingButton(label: 'Đăng ký tham gia', loading: state.busy, onPressed: cubit.register),
        );
      } else if (!open) {
        children.add(Text('Sự kiện hiện không nhận đăng ký.', style: AppTypography.caption));
      }
    } else {
      children
        ..add(StatusChip(_registrationLabels[registration.status]!))
        ..add(Text('Đăng ký lúc ${when(registration.registeredAt)}', style: AppTypography.caption));
      if (registration.status == RegistrationStatus.pendingPayment) {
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
        final payments = _paymentRepository(context);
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
            BlocProvider(
              key: ValueKey('fee-$invoiceId'),
              create: (_) => EventFeePaymentCubit(
                payments,
                context.read<AuthBloc>().state.account!.id,
                ownerCompanyId(context),
                invoiceId,
                onPaid: cubit.load,
              )..start(),
              child: const _EventFeePaymentSection(),
            ),
          );
        }
      }
      if (registration.status == RegistrationStatus.waitlisted) {
        children.add(
          const InlineAlert(message: 'Sự kiện đã đủ chỗ. Doanh nghiệp đang trong danh sách chờ.'),
        );
      }
      if (registration.status == RegistrationStatus.confirmed) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s2),
            child: Text(
              state.attendance == null
                  ? 'Điểm danh: chưa điểm danh. Tại sự kiện, quét mã QR ban tổ chức chiếu để ghi nhận tham dự.'
                  : 'Điểm danh: đã điểm danh lúc ${when(state.attendance!.checkedInAt)} (${_methodLabels[state.attendance!.method] ?? state.attendance!.method}).',
            ),
          ),
        );
        // Only a confirmed registration within the check-in window can open the venue scanner.
        if (state.attendance == null && registration.checkInEligibleFor(event, now)) {
          children.add(
            BlocProvider(
              key: ValueKey('venue-${registration.registrationId}'),
              create: (_) => VenueCheckInCubit(
                context.read<EventRepository>(),
                cubit.tenantId,
                event.eventId,
                onCheckedIn: cubit.load,
              ),
              child: const _VenueScanSection(),
            ),
          );
        } else if (state.attendance == null) {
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
            message:
                'Đăng ký đã thanh toán. Nếu cần hủy, vui lòng liên hệ hiệp hội để được hỗ trợ.',
          ),
        );
      }
      if (registration.cancellableFor(event, now)) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s3),
            child: OutlinedButton(
              onPressed: state.busy ? null : () => _cancel(context),
              child: const Text('Hủy đăng ký'),
            ),
          ),
        );
      }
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

PaymentRepository? _paymentRepository(BuildContext context) {
  try {
    return context.read<PaymentRepository>();
  } on ProviderNotFoundException {
    return null;
  }
}

const _feeCopy = CommunityCopy(
  forbidden: 'Tài khoản không có quyền thanh toán hóa đơn này.',
  notFound: 'Không tìm thấy hóa đơn phí tham dự.',
  conflict: 'Hóa đơn không còn ở trạng thái có thể thanh toán. Kéo xuống để tải lại.',
  unavailable: 'Cổng thanh toán đang gián đoạn. Vui lòng thử lại sau.',
);

/// Paid event: pay the registration's Billing invoice through the configured gateway (PayOS).
class _EventFeePaymentSection extends StatelessWidget {
  const _EventFeePaymentSection();

  @override
  Widget build(BuildContext context) => BlocBuilder<EventFeePaymentCubit, EventFeePaymentState>(
    builder: (context, state) {
      final cubit = context.read<EventFeePaymentCubit>();
      final payUrl = state.payUrl;
      final status = switch (state.intentStatus) {
        'VOID' =>
          'Thanh toán đã hủy. Đăng ký đang được cập nhật; bạn có thể đăng ký lại khi còn chỗ.',
        'SUCCEEDED' => 'Đã thanh toán. Đăng ký sẽ được xác nhận trong giây lát.',
        'PENDING' || 'CREATED' => 'Đang chờ cổng thanh toán xác nhận.',
        'FAILED' || 'CANCELLED' || 'EXPIRED' => 'Lần thanh toán trước không thành công.',
        _ => null,
      };
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (status != null) Text(status, style: AppTypography.caption),
            if (state.paymentStatus != null) PayOsFacts(status: state.paymentStatus!),
            if (state.requiresReconciliation)
              const Text('PayOS đã ghi nhận tiền. Khoản thanh toán đang chờ đối soát.'),
            if (!state.paid && !state.closed && !state.requiresReconciliation && payUrl == null)
              LoadingButton(
                label: 'Thanh toán phí tham dự',
                loading: state.busy,
                onPressed: cubit.pay,
              ),
            if (payUrl != null && !state.paid && !state.closed && !state.requiresReconciliation)
              FilledButton(
                onPressed: () async {
                  await cubit.pay();
                  final verified = cubit.state.payUrl;
                  if (verified != null) {
                    // PayOS opens in a Custom Tab over the app, like membership payments.
                    await launchUrl(Uri.parse(verified), mode: LaunchMode.inAppBrowserView);
                  }
                },
                child: const Text('Mở trang thanh toán'),
              ),
            if (state.started && !state.paid && !state.closed)
              TextButton(
                onPressed: state.busy ? null : cubit.check,
                child: const Text('Tôi đã thanh toán — kiểm tra lại'),
              ),
            if (state.failure != null)
              InlineAlert(
                tone: AlertTone.danger,
                message: communityMessage(state.failure!, _feeCopy),
              ),
          ],
        ),
      );
    },
  );
}

const _venueCopy = CommunityCopy(
  validation: 'Mã QR không đúng định dạng. Hãy quét mã ban tổ chức đang chiếu.',
  forbidden:
      'Mã QR không hợp lệ hoặc đã hết hạn (mã đổi sau mỗi 30 giây), hoặc doanh nghiệp/hội viên không còn đủ điều kiện. Hãy quét lại mã đang chiếu; nếu vẫn lỗi, liên hệ hiệp hội.',
  notFound: 'Không tìm thấy đăng ký của doanh nghiệp cho sự kiện này.',
  conflict: 'Chưa đến giờ sự kiện, sự kiện đã kết thúc hoặc đăng ký chưa đủ điều kiện điểm danh.',
  unavailable: 'Không thể điểm danh lúc này vì dịch vụ đang gián đoạn. Vui lòng thử lại sau.',
);

/// Self check-in: the member scans the rotating venue QR the organizer shows at the event.
class _VenueScanSection extends StatelessWidget {
  const _VenueScanSection();

  @override
  Widget build(BuildContext context) => BlocBuilder<VenueCheckInCubit, VenueCheckInState>(
    builder: (context, state) {
      final cubit = context.read<VenueCheckInCubit>();
      final message = switch (state.outcome) {
        VenueCheckInOutcome.checkedIn => (AlertTone.success, 'Điểm danh thành công.'),
        VenueCheckInOutcome.alreadyCheckedIn => (
          AlertTone.info,
          'Doanh nghiệp đã được điểm danh trước đó.',
        ),
        VenueCheckInOutcome.notVenueCode => (
          AlertTone.warning,
          'Đây không phải mã QR điểm danh sự kiện của BizConnect.',
        ),
        VenueCheckInOutcome.otherEvent => (
          AlertTone.warning,
          'Mã QR này thuộc sự kiện khác. Hãy quét mã tại sự kiện bạn đang xem.',
        ),
        null when state.failure != null => (
          AlertTone.danger,
          communityMessage(state.failure!, _venueCopy),
        ),
        null => null,
      };
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LoadingButton(
              label: 'Quét QR tại sự kiện',
              loading: state.busy,
              onPressed: () async {
                final scanned = await QrScanner.scan(
                  context,
                  title: 'Quét QR điểm danh',
                  hint: 'Hướng camera vào mã QR ban tổ chức đang chiếu tại sự kiện.',
                );
                await cubit.submit(scanned);
              },
            ),
            if (message != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s2),
                child: InlineAlert(tone: message.$1, message: message.$2),
              ),
          ],
        ),
      );
    },
  );
}

class _EventFacts extends StatelessWidget {
  const _EventFacts({required this.event});
  final EventDetail event;

  @override
  Widget build(BuildContext context) {
    String time(DateTime value) {
      final local = vietnamWallTime(value);
      return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (event.description != null) Text(event.description!, style: AppTypography.bodyMedium),
        ListTile(
          contentPadding: EdgeInsets.zero,
          titleTextStyle: AppTypography.bodyLarge,
          title: Text('${when(event.startsAt)} – ${when(event.endsAt)}'),
          subtitle: event.registrationClosesAt == null
              ? null
              : Text('Hạn đăng ký: ${when(event.registrationClosesAt)}'),
        ),
        if (event.venueName != null || event.addressText != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            titleTextStyle: AppTypography.bodyLarge,
            title: Text(event.venueName ?? event.addressText!),
            subtitle: event.venueName != null && event.addressText != null
                ? Text(event.addressText!)
                : null,
          ),
        if (event.onlineUrl != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            titleTextStyle: AppTypography.bodyLarge,
            title: const Text('Tham gia trực tuyến'),
            subtitle: Text(event.onlineUrl!, overflow: TextOverflow.ellipsis),
            onTap: () =>
                launchUrl(Uri.parse(event.onlineUrl!), mode: LaunchMode.externalApplication),
          ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          titleTextStyle: AppTypography.bodyLarge,
          title: Text(
            event.paymentRequired
                ? (event.feeAmount == null
                      ? 'Chưa có thông tin phí'
                      : formatMoney(event.feeAmount!))
                : 'Miễn phí',
          ),
          subtitle: Text(event.capacity == null ? 'Không giới hạn chỗ' : '${event.capacity} chỗ'),
        ),
        const SizedBox(height: AppSpacing.s2),
        Text('Chương trình', style: AppTypography.titleSmall),
        if (event.schedule.isEmpty)
          Text('Chưa có chương trình chi tiết.', style: AppTypography.caption),
        for (final item in event.schedule)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(item.title),
            subtitle: Text(
              '${when(item.startsAt)} – ${time(item.endsAt)}${item.description == null ? '' : '\n${item.description}'}',
            ),
          ),
      ],
    );
  }
}
