import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/community_models.dart';

class CommunityBallotPanel extends StatelessWidget {
  const CommunityBallotPanel({super.key, required this.ballot});

  final VotingParticipation ballot;

  @override
  Widget build(BuildContext context) {
    final ballot = this.ballot;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: const BorderRadius.all(Radius.circular(16)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Thể lệ biểu quyết', style: AppTypography.bodySemiBold),
            const SizedBox(height: 6),
            Text(
              'Mỗi doanh nghiệp một phiếu kín. Sau khi gửi không thể đổi lựa chọn.',
              style: AppTypography.bodyMedium,
            ),
            if (ballot.decisionRule != null)
              Text(
                'Quy tắc thông qua: ${votingDecisionLabel(ballot.decisionRule!)}${ballot.thresholdPercent == null ? '' : ' (${ballot.thresholdPercent}%)'}.',
                style: AppTypography.bodyMedium,
              ),
            if (ballot.minimumTurnoutPercent != null)
              Text(
                'Tỷ lệ tham gia tối thiểu: ${ballot.minimumTurnoutPercent}% doanh nghiệp đủ điều kiện.',
                style: AppTypography.bodyMedium,
              ),
          ],
        ),
      ),
    );
  }
}
