import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/auth/auth_models.dart';
import '../../../../core/widgets/brand_surface.dart';
import '../../../../core/widgets/d/d_initials.dart';

const accountStatusLabels = {
  AccountStatus.pendingVerification: 'Chờ xác thực email',
  AccountStatus.active: 'Đang hoạt động',
  AccountStatus.suspended: 'Đã khóa',
  AccountStatus.unknown: 'Không xác định',
};

Color _statusColor(AccountStatus status) => switch (status) {
  AccountStatus.active => AppColors.success,
  AccountStatus.pendingVerification => AppColors.warning,
  AccountStatus.suspended => AppColors.danger,
  AccountStatus.unknown => AppColors.textMuted,
};

/// Identity header: initials avatar, name, email and a status chip (color + text label).
class AccountSummaryCard extends StatelessWidget {
  const AccountSummaryCard({super.key, required this.account});

  final AuthAccount account;

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(account.status);
    return BrandSurface(
      padding: const EdgeInsets.all(AppSpacing.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('HỒ SƠ CỦA BẠN', style: AppTypography.eyebrow.copyWith(color: AppColors.onBrand)),
          const SizedBox(height: AppSpacing.s4),
          _AccountSummaryText(account: account),
          const SizedBox(height: AppSpacing.s5),
          const Divider(height: 1, color: AppColors.onBrandFill),
          const SizedBox(height: AppSpacing.s3),
          DecoratedBox(
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: AppRadius.pill),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s3,
                vertical: AppSpacing.s1,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.circle, size: 8, color: statusColor),
                  const SizedBox(width: AppSpacing.s1),
                  // Label in body color keeps AA contrast; the color is only a cue.
                  Flexible(
                    child: Text(
                      accountStatusLabels[account.status]!,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountSummaryText extends StatelessWidget {
  const _AccountSummaryText({required this.account});

  final AuthAccount account;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ExcludeSemantics(
          child: Container(
            width: AppSpacing.s12 + AppSpacing.s4,
            height: AppSpacing.s12 + AppSpacing.s4,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.onBrand, shape: BoxShape.circle),
            padding: const EdgeInsets.all(AppSpacing.s2),
            // The circle keeps its size with large text.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                nameInitials(account.displayName),
                style: AppTypography.titleLarge.copyWith(color: AppColors.brandCardGradient.last),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.s3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                account.displayName,
                style: AppTypography.titleMedium.copyWith(color: AppColors.onBrand),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.s1),
              Text(
                account.email,
                style: AppTypography.caption.copyWith(color: AppColors.onBrand),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
