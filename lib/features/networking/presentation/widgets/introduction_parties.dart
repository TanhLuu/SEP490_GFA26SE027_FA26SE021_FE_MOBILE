import 'package:flutter/material.dart';

import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/d_list.dart';
import '../../domain/introduction.dart';
import '../pages/activity_pages_helpers.dart';
import 'activity_party.dart';

/// "A → B" under the introduction's status.
class IntroductionParties extends StatelessWidget {
  const IntroductionParties({
    super.key,
    required this.introduction,
    required this.companyId,
    required this.tenantId,
  });
  final Introduction introduction;
  final String companyId;
  final String tenantId;

  @override
  Widget build(BuildContext context) {
    final own = companyId.toLowerCase();
    final status = introduction.status;
    final waitingForMe = status == 'SENT' && introduction.isRecipient(companyId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(
          waitingForMe ? 'Chờ bạn trả lời' : activityIntroductionStatus[status]?.$1 ?? status,
          style: AppTypography.bodySemiBold.copyWith(
            fontSize: 14,
            color: dStatusColor(status == 'SENT' ? 'PENDING' : status),
          ),
        ),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          children: [
            ActivityParty(
              id: introduction.fromCompanyId,
              own: own,
              tenantId: tenantId,
              name: introduction.fromCompanyName,
            ),
            const Icon(Icons.arrow_forward_rounded, size: 16),
            ActivityParty(
              id: introduction.toCompanyId,
              own: own,
              tenantId: tenantId,
              name: introduction.toCompanyName,
            ),
          ],
        ),
      ],
    );
  }
}
