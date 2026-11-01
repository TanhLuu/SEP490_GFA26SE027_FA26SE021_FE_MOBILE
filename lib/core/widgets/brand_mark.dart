import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';

/// A quiet wordmark for compact business headers.
class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.inverse = false,
    this.business = false,
    this.landing = false,
    this.foregroundColor,
  });

  final bool inverse;
  final bool business;
  final bool landing;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final foreground =
        foregroundColor ??
        (landing && !AppColors.isDark
            ? AppColors.landingBrandInk
            : inverse
            ? AppColors.textInverse
            : AppColors.textPrimary);
    return Semantics(
      label: 'BizConnect',
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          text: 'Biz',
          children: [
            TextSpan(
              text: 'Connect',
              style: TextStyle(
                color: foregroundColor ?? (inverse ? foreground : AppColors.accentStrong),
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.titleMedium.copyWith(
          fontSize: business ? 22 : 24,
          color: foreground,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.8,
        ),
      ),
    );
  }
}
