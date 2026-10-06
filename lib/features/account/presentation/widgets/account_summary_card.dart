import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/auth/auth_models.dart';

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
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lg,
        border: Border.fromBorderSide(BorderSide(color: AppColors.border)),
        boxShadow: [AppColors.cardShadow],
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s4),
        child: Row(
          children: [
            ExcludeSemantics(
              child: CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.primarySubtle,
                child: Text(
                  _initials(account.displayName),
                  style: AppTypography.titleSmall.copyWith(color: AppColors.primary),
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
                    style: AppTypography.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.s1),
                  Text(
                    account.email,
                    style: AppTypography.bodyMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.s2),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: AppRadius.pill,
                      border: Border.all(color: statusColor),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2, vertical: 2),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.circle, size: 8, color: statusColor),
                          const SizedBox(width: AppSpacing.s1),
                          // Label in body color keeps AA contrast; the color is only a cue.
                          Text(
                            accountStatusLabels[account.status]!,
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
