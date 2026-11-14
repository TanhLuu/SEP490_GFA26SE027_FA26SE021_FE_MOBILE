/// One step in a meeting's timeline (created, rescheduled, confirmed…).
final class MeetingHistoryEntry {
  const MeetingHistoryEntry({required this.eventType, this.occurredAt});

  final String eventType;
  final DateTime? occurredAt;
}
