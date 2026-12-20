import 'community_models_helpers.dart';
import 'voting_option.dart';
import 'voting_phase.dart';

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
    this.closedAt,
    this.description,
    this.decisionRule,
    this.thresholdPercent,
    this.minimumTurnoutPercent,
    this.cancellationReason,
    this.closeReason,
    this.resultVisibility,
    this.publishedAt,
    this.phase,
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
      cancellationReason: communityOptional(row, 'cancellationReason'),
      closeReason: communityOptional(row, 'closeReason'),
      resultVisibility: communityOptional(row, 'resultVisibility'),
      publishedAt: communityDate(row, 'publishedAt'),
      opensAt: communityRequiredDate(row, 'opensAt'),
      closesAt: communityRequiredDate(row, 'closesAt'),
      closedAt: communityDate(row, 'closedAt'),
      phase: communityOptional(row, 'phase'),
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

  /// Why the association cancelled the session, or closed it before its closing time.
  final String? cancellationReason, closeReason;
  final String? resultVisibility;
  final DateTime? publishedAt;
  final DateTime opensAt;
  final DateTime closesAt;
  final DateTime? closedAt;
  final List<VotingOption> options;

  /// The Backend's phase at read time; null from an older Backend.
  final String? phase;

  VotingPhase phaseAt(DateTime now) => VotingPhase.of(phase, status, opensAt, closesAt, now);

  bool acceptsVotesAt(DateTime now) => phaseAt(now) == VotingPhase.open;

  bool get canRequestResults =>
      status == 'CLOSED' &&
      (resultVisibility == null ||
          (resultVisibility == 'PUBLISHED_AFTER_CLOSE' && publishedAt != null));

  VotingParticipation voted() => VotingParticipation(
    votingSessionId: votingSessionId,
    title: title,
    status: status,
    hasVoted: true,
    description: description,
    decisionRule: decisionRule,
    thresholdPercent: thresholdPercent,
    minimumTurnoutPercent: minimumTurnoutPercent,
    cancellationReason: cancellationReason,
    closeReason: closeReason,
    resultVisibility: resultVisibility,
    publishedAt: publishedAt,
    opensAt: opensAt,
    closesAt: closesAt,
    closedAt: closedAt,
    options: options,
  );
}
