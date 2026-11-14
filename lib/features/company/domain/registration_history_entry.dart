class RegistrationHistoryEntry {
  const RegistrationHistoryEntry({
    this.fromStatus = '',
    this.toStatus = '',
    this.reason = '',
    this.changedAt = '',
  });
  final String fromStatus;
  final String toStatus;
  final String reason;
  final String changedAt;
}
