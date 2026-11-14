part of 'meeting_proposal_bloc.dart';

sealed class MeetingProposalEvent {
  const MeetingProposalEvent();
}

final class MeetingProposalLoadRequested extends MeetingProposalEvent {
  const MeetingProposalLoadRequested();
}

final class MeetingProposalSubmitted extends MeetingProposalEvent {
  const MeetingProposalSubmitted({
    required this.title,
    required this.meetingType,
    required this.startsAt,
    required this.endsAt,
    required this.invited,
    this.tenantId,
    this.description,
    this.meetingUrl,
    this.locationText,
  });
  final String title;
  final String meetingType;
  final DateTime startsAt;
  final DateTime endsAt;
  final List<String> invited;
  final String? tenantId;
  final String? description;
  final String? meetingUrl;
  final String? locationText;
}
