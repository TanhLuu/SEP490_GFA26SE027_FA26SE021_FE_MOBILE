import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';

/// The block a page leads with: a white sheet with a hairline in light appearance, an ink card
/// in dark appearance; solid, still, no decorative motif.
class BrandSurface extends StatelessWidget {
  const BrandSurface({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.repeat = true,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Kept for existing callers; the surface no longer animates.
  final bool repeat;

  /// Fill instead of ink, e.g. the association's own color.
  final Color? color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color ?? (AppColors.isDark ? AppColors.inverse : AppColors.card),
      borderRadius: AppRadius.xxl,
      border: color == null && !AppColors.isDark ? Border.all(color: AppColors.cardBorder) : null,
    ),
    child: Padding(padding: padding, child: child),
  );
}
