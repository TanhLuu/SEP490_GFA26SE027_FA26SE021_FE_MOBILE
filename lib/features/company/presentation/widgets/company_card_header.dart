import '../../domain/company_record.dart';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';

import 'company_avatar.dart';

/// Name, industry · place and standing of the company, in cream on the premium card.
class CompanyCardHeader extends StatelessWidget {
  const CompanyCardHeader({
    super.key,
    required this.company,
    required this.companyId,
    required this.name,
    required this.place,
    required this.suspended,
  });

  final CompanyRecord company;
  final String companyId;
  final String name;
  final String place;
  final bool suspended;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CompanyAvatar(
          key: ValueKey('logo:${company.logoObjectKey}'),
          companyId: companyId,
          name: name,
          size: 56,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name.isEmpty ? 'Doanh nghiệp' : name,
                style: AppTypography.titleLarge.copyWith(
                  fontSize: 24,
                  height: 29 / 24,
                  fontWeight: FontWeight.w500,
                  color: AppColors.creamOnCard,
                ),
              ),
              const SizedBox(height: 4),
              if (place.isNotEmpty)
                Text(
                  place,
                  style: AppTypography.bodyMedium.copyWith(
                    fontSize: 14,
                    color: AppColors.creamOnCardMuted,
                  ),
                ),
              const SizedBox(height: 2),
              Text(
                suspended ? 'Đang bị đình chỉ' : 'Đang hoạt động',
                style: AppTypography.caption.copyWith(
                  color: suspended ? AppColors.onBrandWarning : AppColors.onBrandSuccess,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
