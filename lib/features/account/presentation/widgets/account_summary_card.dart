import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/auth/auth_models.dart';
import '../../../../core/widgets/premium_card.dart';

const accountStatusLabels = {
  AccountStatus.pendingVerification: 'Chờ xác thực email',
  AccountStatus.active: 'Đang hoạt động',
  AccountStatus.suspended: 'Đã khóa',
  AccountStatus.unknown: 'Không xác định',
};

/// Status dot on the emerald card.
Color _statusColor(AccountStatus status) => switch (status) {
  AccountStatus.active => AppColors.onBrandSuccess,
  AccountStatus.pendingVerification => AppColors.onBrandWarning,
  AccountStatus.suspended => const Color(0xFFFF9C9C),
  AccountStatus.unknown => AppColors.creamOnCardMuted,
};

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  final picked = parts.length > 1 ? [parts.first, parts.last] : parts;
  return picked.map((p) => p.characters.first).join().toUpperCase();
}

/// Identity header on the premium card: initials avatar, name, email and a status chip
/// (color + text label).
class AccountSummaryCard extends StatelessWidget {
  const AccountSummaryCard({super.key, required this.account});

  final AuthAccount account;

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(account.status);
    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'HỒ SƠ CỦA BẠN',
            style: AppTypography.eyebrow.copyWith(color: AppColors.goldOnCard, letterSpacing: 2),
          ),
          const SizedBox(height: AppSpacing.s4),
          _AccountSummaryText(account: account),
          const SizedBox(height: AppSpacing.s5),
          const Divider(height: 1, color: AppColors.goldHairline),
          const SizedBox(height: AppSpacing.s3),
          DecoratedBox(
            decoration: const BoxDecoration(color: AppColors.onBrandFill, borderRadius: AppRadius.pill),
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
                        color: AppColors.creamOnCard,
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
            decoration: const BoxDecoration(color: AppColors.creamOnCard, shape: BoxShape.circle),
            child: Text(
              _initials(account.displayName),
              style: AppTypography.titleLarge.copyWith(color: const Color(0xFF0F3B2E)),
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
                style: AppTypography.titleMedium.copyWith(color: AppColors.creamOnCard),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.s1),
              Text(
                account.email,
                style: AppTypography.caption.copyWith(color: AppColors.creamOnCardMuted),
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
