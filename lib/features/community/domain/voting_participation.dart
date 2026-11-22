import 'community_models_helpers.dart';
import 'voting_option.dart';

/// The Company's own view of a session. The Backend resolves the representing Membership; the
/// client never sends or sees a Membership ID.
final class VotingParticipation {
  const VotingParticipation({
    required this.votingSessionId,
    required this.title,
    required this.status,
    required this.hasVoted,
    required this.opensAt,
    required this.closesAt,
    required this.options,
    this.description,
    this.decisionRule,
    this.thresholdPercent,
    this.minimumTurnoutPercent,
  });

  factory VotingParticipation.fromJson(Object? value) {
    final row = communityMap(value);
    final options = communityList(row['options'])
      ..sort((a, b) => communityInt(a, 'sortOrder').compareTo(communityInt(b, 'sortOrder')));
    return VotingParticipation(
      votingSessionId: communityString(row, 'votingSessionId'),
      title: communityString(row, 'title'),
      status: communityString(row, 'status'),
      hasVoted: communityBool(row, 'hasVoted'),
      description: row['description'] as String?,
      decisionRule: row['decisionRule'] as String?,
      thresholdPercent: (row['thresholdPercent'] as num?)?.toDouble(),
      minimumTurnoutPercent: (row['minimumTurnoutPercent'] as num?)?.toDouble(),
      opensAt: communityRequiredDate(row, 'opensAt'),
      closesAt: communityRequiredDate(row, 'closesAt'),
      options: [
        for (final option in options)
          VotingOption(
            communityString(option, 'votingOptionId'),
            communityString(option, 'optionText'),
          ),
      ],
    );
  }

  final String votingSessionId;
  final String title;
  final String status;
  final bool hasVoted;
  final String? description, decisionRule;
  final double? thresholdPercent, minimumTurnoutPercent;
  final DateTime opensAt;
  final DateTime closesAt;
  final List<VotingOption> options;

  bool acceptsVotesAt(DateTime now) =>
      status == 'OPEN' && !now.isBefore(opensAt) && now.isBefore(closesAt);

  VotingParticipation voted() => VotingParticipation(
    votingSessionId: votingSessionId,
    title: title,
    status: status,
    hasVoted: true,
    description: description,
    decisionRule: decisionRule,
    thresholdPercent: thresholdPercent,
    minimumTurnoutPercent: minimumTurnoutPercent,
    opensAt: opensAt,
    closesAt: closesAt,
    options: options,
  );
}
