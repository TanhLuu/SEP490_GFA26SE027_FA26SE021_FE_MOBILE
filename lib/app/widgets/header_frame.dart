import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';

class HeaderFrame extends StatelessWidget {
  const HeaderFrame({super.key, required this.child, this.onDark = false, this.size = 38.0});
  final Widget child;
  final bool onDark;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: onDark ? AppColors.onBrandHairline : AppColors.card,
      borderRadius: AppRadius.pill,
    ),
    // Drawn over the button so the hairline takes no room from it.
    foregroundDecoration: onDark
        ? null
        : BoxDecoration(
            borderRadius: AppRadius.pill,
            border: Border.all(color: AppColors.cardBorder),
          ),
    child: Theme(
      data: Theme.of(context).copyWith(
        iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(
            foregroundColor: onDark ? AppColors.textInverse : AppColors.textPrimary,
            minimumSize: Size(size, size),
            padding: EdgeInsets.zero,
          ),
        ),
        iconTheme: IconThemeData(
          color: onDark ? AppColors.textInverse : AppColors.textPrimary,
          size: 20,
        ),
      ),
      child: Center(child: child),
    ),
  );
}
