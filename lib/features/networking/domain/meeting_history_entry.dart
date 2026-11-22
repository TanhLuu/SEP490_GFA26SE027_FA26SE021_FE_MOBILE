/// One step in a meeting's timeline (created, rescheduled, confirmed…).
final class MeetingHistoryEntry {
  const MeetingHistoryEntry({required this.eventType, this.occurredAt, this.changedByAccountId});

  final String eventType;
  final DateTime? occurredAt;
  final String? changedByAccountId;
}
