part of 'meeting_pages.dart';

class _MeetingDetailContent extends StatelessWidget {
  const _MeetingDetailContent({required this.meeting});

  final Meeting meeting;

  @override
  Widget build(BuildContext context) {
    final meeting = this.meeting;
    return DFactGroup([
      (
        icon: Icons.schedule_rounded,
        label: 'Thời gian',
        value: '${when(meeting.startsAt)} – ${when(meeting.endsAt)}',
        onTap: null,
      ),
      if (meeting.meetingType == 'ONLINE' && meeting.meetingUrl != null)
        (
          icon: Icons.videocam_outlined,
          label: 'Họp trực tuyến',
          value: 'Mở đường dẫn họp',
          onTap: () =>
              launchUrl(Uri.parse(meeting.meetingUrl!), mode: LaunchMode.externalApplication),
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
