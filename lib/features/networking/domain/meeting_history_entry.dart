/// One step in a meeting's timeline (created, rescheduled, confirmed…).
final class MeetingHistoryEntry {
  const MeetingHistoryEntry({
    required this.eventType,
    this.occurredAt,
    this.details,
    this.changedByAccountId,
  });

  final String eventType;
  final String? details;
  final DateTime? occurredAt;
  final String? changedByAccountId;
}
