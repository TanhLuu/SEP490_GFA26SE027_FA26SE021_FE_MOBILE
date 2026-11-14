import 'meeting_participant.dart';
import 'networking_models_helpers.dart';

final class Meeting {
  const Meeting({
    required this.meetingId,
    required this.connectionId,
    required this.title,
    required this.meetingType,
    required this.status,
    required this.version,
    required this.createdByAccountId,
    this.startsAt,
    this.endsAt,
    this.description,
    this.locationText,
    this.meetingUrl,
    this.participants = const [],
  });

  factory Meeting.fromJson(Map<String, dynamic> row, [List<MeetingParticipant>? participants]) =>
      Meeting(
        meetingId: networkingString(row, 'meetingId'),
        connectionId: networkingString(row, 'connectionId'),
        title: networkingString(row, 'title'),
        meetingType: networkingString(row, 'meetingType'),
        status: networkingString(row, 'status'),
        version: networkingInt(row, 'version'),
        createdByAccountId: networkingString(row, 'createdByAccountId'),
        startsAt: networkingDate(row, 'startsAt'),
        endsAt: networkingDate(row, 'endsAt'),
        description: networkingOptional(row, 'description'),
        locationText: networkingOptional(row, 'locationText'),
        meetingUrl: networkingOptional(row, 'meetingUrl'),
        participants: participants ?? const [],
      );

  factory Meeting.detailFromJson(Object? value) {
    final row = networkingMap(value);
    return Meeting.fromJson(networkingMap(row['meeting']), [
      for (final item in networkingList(row['participants']))
        MeetingParticipant(
          networkingString(item, 'companyId'),
          networkingString(item, 'accountId'),
          networkingString(item, 'responseStatus'),
          accountName: networkingOptional(item, 'accountName'),
          companyName: networkingOptional(item, 'companyName'),
        ),
    ]);
  }

  final String meetingId;
  final String connectionId;
  final String title;
  final String meetingType;
  final String status;
  final int version;
  final String createdByAccountId;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final String? description;
  final String? locationText;
  final String? meetingUrl;
  final List<MeetingParticipant> participants;

  bool get active => status == 'PROPOSED' || status == 'CONFIRMED';

  MeetingParticipant? participantFor(String? accountId) {
    if (accountId == null) return null;
    for (final participant in participants) {
      if (networkingSame(participant.accountId, accountId)) return participant;
    }
    return null;
  }

  /// Completion is allowed only for a CONFIRMED meeting whose start time has passed.
  bool completableAt(DateTime now) =>
      status == 'CONFIRMED' && startsAt != null && !now.isBefore(startsAt!);
}
