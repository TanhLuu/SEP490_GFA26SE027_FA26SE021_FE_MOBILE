import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/record_widgets.dart';

import 'business_association_bar_helpers.dart';

/// One horizontal band: identity expands; narrow layouts use an accessible status dot.
class BusinessAssociationBarBand extends StatelessWidget {
  const BusinessAssociationBarBand({
    super.key,
    required this.label,
    required this.onDark,
    this.status,
    this.trailing,
  });
  final String label;
  final String? status;
  final bool onDark;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
    child: LayoutBuilder(
      builder: (context, bounds) {
        final compactStatus =
            bounds.maxWidth < 420 || MediaQuery.textScalerOf(context).scale(14) > 18;
        final badge = status != null && !onDark
            ? StatusBadge(label: businessAssociationBarStatus(status!), tone: statusToneOf(status!))
            : null;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: onDark ? AppColors.onBrandHairline : AppColors.subtle,
                borderRadius: AppRadius.sm,
              ),
              child: Icon(
                Icons.groups_rounded,
                size: 19,
                color: onDark ? AppColors.textInverse : AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: AppSpacing.s2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (status != null)
                    Text(
                      'Hiệp hội đang xem',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        fontSize: 11.5,
                        color: onDark ? AppColors.textInverseMuted : AppColors.textMuted,
                      ),
                    ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySemiBold.copyWith(
                      fontSize: 14,
                      color: onDark ? AppColors.textInverse : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: AppSpacing.s2),
              if (compactStatus)
                Tooltip(
                  message: businessAssociationBarStatus(status!),
                  child: Semantics(
                    label: 'Trạng thái: ${businessAssociationBarStatus(status!)}',
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: StatusBadge.colorOf(statusToneOf(status!)),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                )
              else
                badge,
            ],
            ?trailing,
          ],
        );
      },
    ),
  );
}
