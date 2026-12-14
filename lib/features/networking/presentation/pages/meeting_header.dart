part of 'meeting_pages.dart';

class _MeetingHeader extends StatelessWidget {
  const _MeetingHeader({required this.meeting, required this.mine});

  final Meeting meeting;
  final MeetingParticipant? mine;

  @override
  Widget build(BuildContext context) {
    final mine = this.mine;
    return DDetailHeader(
      eyebrow: 'Lịch hẹn giao thương',
      title: meeting.title,
      status:
          meeting.status == 'PROPOSED' &&
              meeting.editableAt(DateTime.now()) &&
              mine?.responseStatus == 'PENDING'
          ? 'Chờ bạn xác nhận'
          : meeting.labelAt(DateTime.now(), meetingStatusLabels[meeting.status] ?? meeting.status),
      statusColor: dStatusColor(meeting.status),
      detail: mine == null
          ? null
          : 'bạn: ${participantResponseLabels[mine.responseStatus] ?? mine.responseStatus}',
    );
  }
}
