import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import '../membership_routes.dart';

class MembershipFindAssociationTile extends StatelessWidget {
  const MembershipFindAssociationTile({super.key});

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.card,
    shape: const RoundedRectangleBorder(borderRadius: AppRadius.xl),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => context.push(intakePath),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.add_circle_outline_rounded, size: 24, color: AppColors.textPrimary),
            const SizedBox(width: AppSpacing.s4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tìm hiệp hội để tham gia',
                    style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    'Tìm hiệp hội phù hợp và gửi yêu cầu gia nhập.',
                    style: AppTypography.caption,
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: AppColors.textPlaceholder),
          ],
        ),
      ),
    ),
  );
}
