import '../../../../core/utils/date_format.dart';

import 'package:flutter/material.dart';

import 'package:url_launcher/url_launcher.dart';
import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';

import '../../domain/event_models.dart';

import 'event_facts_and_program.dart';

Future<void> openEventLink(BuildContext context, Uri uri) async {
  try {
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
  } on Exception {
    // The OS can reject an external intent even when the URL is valid.
  }
  if (context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Không thể mở đường dẫn.')));
  }
}

class EventFacts extends StatelessWidget {
  const EventFacts({super.key, required this.event, this.registration, this.onJoinMeeting});
  final RegistrationStatus? registration;
  final VoidCallback? onJoinMeeting;
  final EventDetail event;

  @override
  Widget build(BuildContext context) {
    String time(DateTime value) {
      final local = vietnamWallTime(value);
      return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    }

    Widget fact(IconData icon, String title, String? subtitle, {VoidCallback? onTap}) => InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 22, color: AppColors.textSecondary),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w600)),
                  if (subtitle != null) Text(subtitle, style: AppTypography.caption),
                ],
              ),
            ),
            if (onTap != null) Icon(Icons.chevron_right_rounded, color: AppColors.textPlaceholder),
          ],
        ),
      ),
    );
    final now = DateTime.now();
    final canJoin = event.meetingLinkAt(now, registration) != null;
    final address = event.addressText;
    final facts = [
      fact(
        Icons.calendar_today_outlined,
        '${when(event.startsAt)} – ${when(event.endsAt)}',
        event.registrationClosesAt == null
            ? null
            : 'Hạn đăng ký: ${when(event.registrationClosesAt)}',
      ),
      if (event.eventFormat == EventFormat.offline)
        fact(
          Icons.place_outlined,
          [event.eventFormat.label, if (event.venueName != null) event.venueName!].join(' · '),
          address,
          onTap: address == null
              ? null
              : () => openEventLink(
                  context,
                  Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': address}),
                ),
        )
      else
        fact(
          Icons.videocam_outlined,
          canJoin ? 'Tham gia trực tuyến' : 'Trực tuyến',
          !event.meetingAvailableAt(now) || canJoin
              ? null
              : event.readOnly
              ? 'Đường dẫn tham gia không hiển thị khi hiệp hội ngừng hoạt động.'
              : switch (registration) {
                  RegistrationStatus.pendingPayment => 'Hoàn tất thanh toán để nhận đường dẫn.',
                  RegistrationStatus.waitlisted =>
                    'Bạn đang trong danh sách chờ. Đường dẫn sẽ hiện khi đăng ký được xác nhận.',
                  RegistrationStatus.confirmed =>
                    'Chưa có đường dẫn. Hãy tải lại thông tin sự kiện.',
                  _ => 'Đường dẫn tham gia hiện khi đăng ký được xác nhận.',
                },
          onTap: canJoin ? onJoinMeeting : null,
        ),
      fact(
        Icons.confirmation_number_outlined,
        event.paymentRequired
            ? (event.feeAmount == null ? 'Chưa có thông tin phí' : formatMoney(event.feeAmount!))
            : 'Miễn phí',
        event.capacity == null ? 'Không giới hạn chỗ' : '${event.capacity} chỗ',
      ),
      if (event.registeredCount != null)
        fact(
          Icons.people_outline,
          event.capacity == null
              ? 'Đã xác nhận: ${event.registeredCount} người'
              : 'Đã xác nhận: ${event.registeredCount} / ${event.capacity} chỗ',
          [
            if (event.paymentRequired && (event.pendingPaymentCount ?? 0) > 0)
              'Giữ chỗ chờ thanh toán: ${event.pendingPaymentCount}',
            if ((event.waitlistedCount ?? 0) > 0) 'Danh sách chờ: ${event.waitlistedCount}',
            if (event.registrationOpenAt(DateTime.now()) && event.remainingSeats != null)
              'Còn ${event.remainingSeats} chỗ',
          ].join('\n'),
        ),
    ];
    return EventFactsAndProgram(facts: facts, event: event, time: time);
  }
}
