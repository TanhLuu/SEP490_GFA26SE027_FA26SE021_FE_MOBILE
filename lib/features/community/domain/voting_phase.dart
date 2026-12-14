enum VotingPhase {
  scheduled,
  open,
  ended,
  cancelled,
  unavailable;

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
