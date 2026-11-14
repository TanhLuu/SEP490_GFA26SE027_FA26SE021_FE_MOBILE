import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';

class HeaderFrame extends StatelessWidget {
  const HeaderFrame({super.key, required this.child, this.onDark = false});
  final Widget child;
  final bool onDark;

  @override
  Widget build(BuildContext context) => Container(
    width: AppSpacing.minTouchTarget,
    height: AppSpacing.minTouchTarget,
    decoration: BoxDecoration(
      color: onDark ? AppColors.onBrandHairline : AppColors.subtle,
      borderRadius: AppRadius.pill,
    ),
    child: Theme(
      data: Theme.of(context).copyWith(
        iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(
            foregroundColor: onDark ? AppColors.textInverse : AppColors.textPrimary,
            minimumSize: const Size(AppSpacing.minTouchTarget, AppSpacing.minTouchTarget),
            padding: EdgeInsets.zero,
          ),
        ),
        iconTheme: IconThemeData(color: onDark ? AppColors.textInverse : AppColors.textPrimary),
      ),
      child: Center(child: child),
    ),
  );
}
