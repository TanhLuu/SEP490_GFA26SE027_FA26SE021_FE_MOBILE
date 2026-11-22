import 'package:flutter/material.dart';

import '../../../../app/theme/app_typography.dart';

import '../pages/company_name.dart';

class ActivityParty extends StatelessWidget {
  const ActivityParty({
    super.key,
    required this.id,
    required this.own,
    required this.tenantId,
    this.name,
  });
  final String id;
  final String own;
  final String tenantId;
  final String? name;

  @override
  Widget build(BuildContext context) => id.toLowerCase() == own
      ? Text('Doanh nghiệp của bạn', style: AppTypography.bodySemiBold)
      : CompanyName(
          tenantId: tenantId,
          companyId: id,
          name: name,
          style: AppTypography.bodySemiBold,
        );
}
