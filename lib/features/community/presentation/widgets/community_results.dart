import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import '../../domain/community_models.dart';

class CommunityResults extends StatelessWidget {
  const CommunityResults({super.key, required this.results});
  final VotingResults results;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(top: AppSpacing.s4),
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Kết quả đã công bố', style: AppTypography.titleSmall),
          if (results.minimumTurnoutPercent != null)
            Text(
              'Tối thiểu ${results.requiredVotes} / ${results.totalEligible} phiếu (${results.minimumTurnoutPercent}%). '
              '${!results.quorumReached
                  ? 'Chưa đủ tỷ lệ tham gia; kết quả không được công nhận.'
                  : results.recognized
                  ? 'Đã đủ tỷ lệ tham gia.'
                  : 'Kết quả tạm thời; chờ đóng phiên.'}',
            ),
          Text(
            'Đã bỏ phiếu ${results.totalVotesCast} / ${results.totalEligible} đủ điều kiện',
            style: AppTypography.caption,
          ),
          Text('Tỷ lệ tham gia: ${results.turnoutPercentage.toStringAsFixed(1)}%'),
          for (final option in results.options) ...[
            const SizedBox(height: AppSpacing.s2),
            Text(
              '${option.optionText}: ${option.count} phiếu (${option.percentage.toStringAsFixed(1)}%)${results.recognized && results.qualifyingOptionIds.contains(option.id) ? ' · Đạt' : ''}',
            ),
            LinearProgressIndicator(value: (option.percentage / 100).clamp(0, 1)),
          ],
          if (results.decisionRule != null)
            Text(
              'Quy tắc: ${votingDecisionLabel(results.decisionRule!)}. ${results.isTie
                  ? 'Kết quả hòa giữa các phương án nhiều phiếu nhất.'
                  : !results.recognized || results.qualifyingOptionIds.isEmpty
                  ? 'Chưa có phương án đạt.'
                  : '${results.qualifyingOptionIds.length} phương án đạt.'}',
            ),
        ],
      ),
    ),
  );
}
