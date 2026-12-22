import '../../../../app/theme/app_colors.dart';
import 'association_tint.dart';

import 'package:flutter/material.dart';
import 'open_member_detail.dart';

import '../../../../app/theme/app_typography.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';

import 'membership_card_pill.dart';

class MembershipCardSummary extends StatelessWidget {
  const MembershipCardSummary({
    super.key,
    required this.inSpace,
    required this.detail,
    required this.package,
    required this.soft,
    required this.tenantId,
    required this.name,
    required this.term,
    required this.soon,
    required this.openSpace,
  });

  final bool inSpace;
  final String detail;
  final String package;
  final Color soft;
  final String tenantId;
  final String name;
  final String term;
  final bool soon;
  final void Function(String) openSpace;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: inSpace ? () => openSpace(communityPath) : () => openMemberDetail(context, detail),
      splashColor: AppColors.isDark ? AppColors.onBrandHairline : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 14, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    package.isEmpty ? 'Chưa chọn gói' : package,
                    style: AppTypography.caption.copyWith(color: soft),
                  ),
                ),
                const SizedBox(width: 8),
                MembershipCardPill(
                  label: 'Gói & hội phí',
                  onTap: () => openMemberDetail(context, detail),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                AssociationMark(
                  tenantId: tenantId,
                  name: name,
                  size: 42,
                  onColor: AppColors.isDark,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    name.isEmpty ? 'Hiệp hội' : name,
                    style: AppTypography.titleLarge.copyWith(
                      fontSize: 19,
                      height: 25 / 19,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.3,
                      color: AppColors.isDark ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              term,
              style: AppTypography.bodyMedium.copyWith(
                fontSize: 14,
                color: AppColors.isDark
                    ? (soon ? AppColors.onBrandWarning : AppColors.onBrandMuted)
                    : (soon ? AppColors.warningText : AppColors.textSecondary),
                fontWeight: soon ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
