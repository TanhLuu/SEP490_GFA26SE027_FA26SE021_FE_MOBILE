// Counterparty representatives the Backend has already disclosed to this participant: who sent
// the pending request (when they requested) or accepted it (when we requested), and senders of
// their messages. There is no representative directory API.

// ── Meetings ────────────────────────────────────────────────────────────────────────────

final class MeetingParticipant {
  const MeetingParticipant(
    this.companyId,
    this.accountId,
    this.responseStatus, {
    this.accountName,
    this.companyName,
  });
  final String? accountName;
  final String? companyName;
  final String companyId;
  final String accountId;
  final String responseStatus;
}
