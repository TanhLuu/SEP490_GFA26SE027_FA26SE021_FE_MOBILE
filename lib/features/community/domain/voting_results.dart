import 'community_models_helpers.dart';
import 'voting_option_result.dart';

/// Aggregate tallies only; the contract carries no voter identity.
final class VotingResults {
  const VotingResults({
    required this.totalEligible,
    required this.totalVotesCast,
    required this.options,
    this.minimumTurnoutPercent,
    this.requiredVotes = 0,
    this.quorumReached = true,
    this.recognized = false,
    this.turnoutPercentage = 0,
    this.decisionRule,
    this.qualifyingOptionIds = const [],
    this.isTie = false,
  });

  factory VotingResults.fromJson(Object? value) {
    final row = communityMap(value);
    final decision = row['decision'] is Map ? communityMap(row['decision']) : null;
    return VotingResults(
      totalEligible: communityInt(row, 'totalEligible'),
      totalVotesCast: communityInt(row, 'totalVotesCast'),
      minimumTurnoutPercent: (row['minimumTurnoutPercent'] as num?)?.toDouble(),
      requiredVotes: (row['requiredVotes'] as num?)?.toInt() ?? 0,
      quorumReached: row['quorumReached'] == true,
      recognized: row['recognized'] == true,
      turnoutPercentage: (row['turnoutPercentage'] as num?)?.toDouble() ?? 0,
      decisionRule: decision?['rule'] as String?,
      qualifyingOptionIds: (decision?['qualifyingOptionIds'] as List?)?.cast<String>() ?? const [],
      isTie: decision?['isTie'] == true,
      options: [
        for (final option in communityList(row['options']))
          VotingOptionResult(
            communityString(option, 'optionText'),
            communityInt(option, 'count'),
            (option['percentage'] as num?)?.toDouble() ?? 0,
            id: communityString(option, 'votingOptionId'),
          ),
      ],
    );
  }

  final int totalEligible;
  final int totalVotesCast;
  final double? minimumTurnoutPercent;
  final int requiredVotes;
  final bool quorumReached;
  final bool recognized;
  final double turnoutPercentage;
  final String? decisionRule;
  final List<String> qualifyingOptionIds;
  final bool isTie;
  final List<VotingOptionResult> options;
}
