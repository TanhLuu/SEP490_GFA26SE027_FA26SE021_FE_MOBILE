import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';

class HeaderFrame extends StatelessWidget {
  const HeaderFrame({super.key, required this.child, this.onDark = false, this.size = 38.0});
  final Widget child;
  final bool onDark;
  final double size;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    // Drawn behind the button, so a badge (the bell's unread count) stays on top of the
    // hairline; a DecoratedBox adds no padding, so the hairline takes no room either.
    decoration: BoxDecoration(
      color: onDark ? AppColors.onBrandHairline : AppColors.card,
      borderRadius: AppRadius.pill,
      border: onDark ? null : Border.all(color: AppColors.cardBorder),
    ),
    child: SizedBox(
      width: size,
      height: size,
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
    ),
  );
}
