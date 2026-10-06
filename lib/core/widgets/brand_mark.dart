import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';

/// BizConnect logo mark + wordmark. [inverse] is for the primary-colored brand panel.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.inverse = false});

  final bool inverse;

  @override
  Widget build(BuildContext context) {
    final foreground = inverse ? AppColors.onPrimary : AppColors.textPrimary;
    return Semantics(
      label: 'BizConnect',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: inverse ? AppColors.surface : AppColors.primary,
              borderRadius: AppRadius.md,
            ),
            child: Text(
              'BC',
              style: AppTypography.button.copyWith(
                color: inverse ? AppColors.primary : AppColors.onPrimary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s2),
          Text('BizConnect', style: AppTypography.titleSmall.copyWith(color: foreground)),
        ],
      ),
    );
  }
}
