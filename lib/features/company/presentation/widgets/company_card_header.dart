import '../../domain/company_record.dart';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

import 'package:bizconnect_mobile/features/networking/networking_api.dart';

import '../../../../app/theme/app_typography.dart';

import 'company_avatar.dart';

class CompanyCardActions extends StatelessWidget {
  const CompanyCardActions({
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
    final company = this.company;
    final companyId = this.companyId;
    final name = this.name;
    final place = this.place;
    final suspended = this.suspended;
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
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.5,
                ),
              ),
              const SizedBox(height: 4),
              if (place.isNotEmpty)
                Text(place, style: AppTypography.bodyMedium.copyWith(fontSize: 14)),
              const SizedBox(height: 2),
              Text(
                suspended ? 'Đang bị đình chỉ' : 'Đang hoạt động',
                style: AppTypography.caption.copyWith(
                  color: suspended ? AppColors.danger : AppColors.successText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Semantics(
          button: true,
          label: 'Mở danh thiếp số',
          excludeSemantics: true,
          child: Material(
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.md,
              side: BorderSide(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => showPersonalBusinessCard(context, companyId),
              child: SizedBox(
                width: 64,
                height: 64,
                child: Icon(Icons.qr_code_2_rounded, size: 40, color: AppColors.textPrimary),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
