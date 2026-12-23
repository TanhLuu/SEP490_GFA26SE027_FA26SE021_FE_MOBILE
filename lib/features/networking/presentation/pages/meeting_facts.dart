part of 'meeting_pages.dart';

class _MeetingFacts extends StatelessWidget {
  const _MeetingFacts({required this.meeting});

  final Meeting meeting;

  @override
  Widget build(BuildContext context) {
    final joinable =
        meeting.status == 'CONFIRMED' &&
        meeting.endsAt?.isAfter(DateTime.now()) == true &&
        meeting.meetingUrl != null;
    return DFactGroup([
      (
        icon: Icons.schedule_rounded,
        label: 'Thời gian',
        value: formatPeriod(meeting.startsAt, meeting.endsAt),
        onTap: null,
      ),
      if (meeting.meetingType == 'ONLINE' && joinable)
        (
          icon: Icons.videocam_outlined,
          label: 'Họp trực tuyến',
          value: 'Mở đường dẫn họp',
          onTap: () =>
              launchUrl(Uri.parse(meeting.meetingUrl!), mode: LaunchMode.externalApplication),
        ),
      if (meeting.meetingType == 'ONLINE' && !joinable)
        (
          icon: Icons.videocam_outlined,
          label: 'Hình thức',
          value: meeting.editableAt(DateTime.now())
              ? 'Họp trực tuyến. Đường dẫn họp hiện ra khi lịch được xác nhận.'
              : 'Họp trực tuyến',
          onTap: null,
        ),
      if (meeting.meetingType == 'OFFLINE' && meeting.locationText != null)
        (icon: Icons.place_outlined, label: 'Địa điểm', value: meeting.locationText!, onTap: null),
      (
        icon: Icons.handshake_outlined,
        label: 'Kết nối',
        value: 'Mở kết nối của lịch hẹn',
        onTap: () => context.push(networkingConnectionPath(meeting.connectionId)),
      ),
    ]);
  }
}
