part of 'meeting_pages.dart';

class _MeetingDetailSection2 extends StatelessWidget {
  const _MeetingDetailSection2({required this.meeting, required this.mine});

  final Meeting meeting;
  final MeetingParticipant? mine;

  @override
  Widget build(BuildContext context) {
    final meeting = this.meeting;
    final mine = this.mine;
    return DDetailHeader(
      eyebrow: 'Lịch hẹn giao thương',
      title: meeting.title,
      status: meetingStatusLabels[meeting.status] ?? meeting.status,
      statusColor: dStatusColor(meeting.status),
      detail: mine == null
          ? null
          : 'bạn: ${participantResponseLabels[mine.responseStatus] ?? mine.responseStatus}',
    );
  }
}
