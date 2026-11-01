import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/auth/auth_models.dart';
import '../../../../core/widgets/brand_surface.dart';

const accountStatusLabels = {
  AccountStatus.pendingVerification: 'Chờ xác thực email',
  AccountStatus.active: 'Đang hoạt động',
  AccountStatus.locked: 'Đang bị khóa',
  AccountStatus.suspended: 'Tạm ngưng',
  AccountStatus.deactivated: 'Ngừng hoạt động',
  AccountStatus.unknown: 'Không xác định',
};

Color _statusColor(AccountStatus status) => switch (status) {
  AccountStatus.active => AppColors.success,
  AccountStatus.pendingVerification => AppColors.warning,
  AccountStatus.locked || AccountStatus.suspended || AccountStatus.deactivated => AppColors.danger,
  AccountStatus.unknown => AppColors.textMuted,
};

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  final picked = parts.length > 1 ? [parts.first, parts.last] : parts;
  return picked.map((p) => p.characters.first).join().toUpperCase();
}

/// Identity header: initials avatar, name, email and a status chip (color + text label).
class AccountSummaryCard extends StatelessWidget {
  const AccountSummaryCard({super.key, required this.account});

  final AuthAccount account;

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(account.status);
    return BrandSurface(
      repeat: false,
      padding: const EdgeInsets.all(AppSpacing.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'HỒ SƠ CỦA BẠN',
            style: AppTypography.eyebrow.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.s4),
          Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primarySubtle,
                    borderRadius: AppRadius.md,
                  ),
                  child: Text(
                    _initials(account.displayName),
                    style: AppTypography.titleSmall.copyWith(color: AppColors.primaryDeep),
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
                      style: AppTypography.titleLarge,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.s1),
                    Text(
                      account.email,
                      style: AppTypography.caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s5),
          Divider(height: 1, color: AppColors.border),
          const SizedBox(height: AppSpacing.s3),
          DecoratedBox(
            decoration: BoxDecoration(color: AppColors.subtle, borderRadius: AppRadius.xs),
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
