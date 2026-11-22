import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

/// The association in view as one line: status dot, name and, with several associations, a chevron.
class BusinessAssociationBarLine extends StatelessWidget {
  const BusinessAssociationBarLine({
    super.key,
    required this.label,
    required this.active,
    required this.canPick,
    this.onTap,
  });
  final String label;
  final bool active;
  final bool canPick;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    label: canPick ? 'Hiệp hội đang xem: $label. Đổi hiệp hội' : 'Hiệp hội đang xem: $label',
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: AppRadius.sm,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: active ? AppColors.success : AppColors.textPlaceholder,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyMedium.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (canPick) ...[
              const SizedBox(width: 2),
              Icon(Icons.expand_more_rounded, size: 18, color: AppColors.textSecondary),
            ],
          ],
        ),
      ),
    ),
  );
}
