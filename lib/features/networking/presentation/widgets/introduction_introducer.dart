import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../domain/introduction.dart';
import '../pages/company_name.dart';

/// "Giới thiệu bởi: …", marking introductions the owner's company made.
class IntroductionIntroducer extends StatelessWidget {
  const IntroductionIntroducer({
    super.key,
    required this.introduction,
    required this.companyId,
    required this.tenantId,
  });
  final Introduction introduction;
  final String companyId;
  final String tenantId;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.s1,
    runSpacing: AppSpacing.s1,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text('Giới thiệu bởi:', style: AppTypography.caption),
      if (introduction.byBusiness && introduction.introducerId.isNotEmpty)
        CompanyName(
          tenantId: tenantId,
          companyId: introduction.introducerId,
          name: introduction.introducerName,
          style: AppTypography.bodySemiBold,
        )
      else
        Text('Chưa có thông tin người giới thiệu', style: AppTypography.caption),
      if (introduction.introducedBy(companyId))
        Text('(bạn giới thiệu)', style: AppTypography.caption),
    ],
  );
}
