enum VotingPhase {
  scheduled,
  open,
  ended,
  cancelled,
  unavailable;

  /// Uses the Backend's `phase` (computed when the session was read) for what only it knows: a session that
  /// started without a voter list yet (PREPARING) and the final states. The start and the closing time are
  /// still applied here at [now], so votes stop at `closesAt` without waiting for a reload. Without a
  /// `phase` (an older Backend) the local rule alone decides.
  static VotingPhase of(
    String? serverPhase,
    String status,
    DateTime? opensAt,
    DateTime closesAt,
    DateTime now,
  ) => switch (serverPhase) {
    'CANCELLED' => cancelled,
    'CLOSED' => ended,
    'DRAFT' || 'PREPARING' => unavailable,
    _ => at(status, opensAt, closesAt, now),
  };

  static VotingPhase at(String status, DateTime? opensAt, DateTime closesAt, DateTime now) =>
      switch (status) {
        'CANCELLED' => cancelled,
        'CLOSED' => ended,
        'OPEN' when !now.isBefore(closesAt) => ended,
        'OPEN' when opensAt != null && now.isBefore(opensAt) => scheduled,
        'OPEN' => open,
        _ => unavailable,
      };
}
