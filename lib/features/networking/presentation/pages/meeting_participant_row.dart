part of 'meeting_pages.dart';

class _MeetingDetailDetails extends StatelessWidget {
  const _MeetingDetailDetails({
    required this.participant,
    required this.index,
    required this.meeting,
    required this.who,
  });

  final MeetingParticipant participant;
  final int index;
  final Meeting meeting;

  final String Function(MeetingParticipant) who;

  @override
  Widget build(BuildContext context) {
    final participant = this.participant;
    final index = this.index;
    final meeting = this.meeting;
    final who = this.who;
    return DListRow(
      leading: CompanyAvatar(
        companyId: participant.companyId,
        name: participant.companyName ?? 'Bạn',
        size: 36,
      ),
      title: who(participant),
      lead: participantResponseLabels[participant.responseStatus] ?? participant.responseStatus,
      leadColor: dStatusColor(participant.responseStatus),
      last: index == meeting.participants.length - 1,
    );
  }
}
