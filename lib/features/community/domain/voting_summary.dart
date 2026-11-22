import 'community_models_helpers.dart';

final class VotingSummary {
  const VotingSummary({
    required this.votingSessionId,
    required this.title,
    required this.status,
    required this.closesAt,
  });

  factory VotingSummary.fromJson(Map<String, dynamic> row) => VotingSummary(
    votingSessionId: communityString(row, 'votingSessionId'),
    title: communityString(row, 'title'),
    status: communityString(row, 'status'),
    closesAt: communityRequiredDate(row, 'closesAt'),
  );

  final String votingSessionId;
  final String title;
  final String status;
  final DateTime closesAt;
}
