import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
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
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: inverse ? AppColors.surface : AppColors.primary,
              borderRadius: const BorderRadius.all(Radius.circular(12)),
              boxShadow: inverse ? null : const [AppColors.cardShadow],
            ),
            child: Text(
              'BC',
              style: TextStyle(
                fontFamily: AppTypography.serifFamily,
                fontSize: 12,
                letterSpacing: 1,
                color: inverse ? AppColors.primary : AppColors.onPrimary,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'BizConnect',
            style: AppTypography.titleSmall.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }
}
