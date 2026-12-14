import 'community_models_helpers.dart';
import 'voting_phase.dart';

final class VotingSummary {
  const VotingSummary({
    required this.votingSessionId,
    required this.title,
    required this.status,
    required this.closesAt,
    this.closedAt,
    this.opensAt,
    this.hasVoted,
  });

  factory VotingSummary.fromJson(Map<String, dynamic> row) => VotingSummary(
    votingSessionId: communityString(row, 'votingSessionId'),
    title: communityString(row, 'title'),
    status: communityString(row, 'status'),
    closesAt: communityRequiredDate(row, 'closesAt'),
    closedAt: communityDate(row, 'closedAt'),
    opensAt: communityDate(row, 'opensAt'),
    hasVoted: row['hasVoted'] as bool?,
  );

  final String votingSessionId;
  final String title;
  final String status;
  final DateTime closesAt;
  final DateTime? closedAt;
  final DateTime? opensAt;
  final bool? hasVoted;

  VotingPhase phaseAt(DateTime now) => VotingPhase.at(status, opensAt, closesAt, now);
}
