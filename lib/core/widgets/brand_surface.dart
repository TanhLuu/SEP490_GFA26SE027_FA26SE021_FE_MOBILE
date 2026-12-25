import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';

/// The green card for the one block a page leads with (design D). Text on it uses the fixed
/// `onBrand` colors: the green is the same in light and dark appearance.
class BrandSurface extends StatelessWidget {
  const BrandSurface({super.key, required this.child, required this.padding});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: AppRadius.xxl,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: AppColors.brandCardGradient,
      ),
    ),
    child: Padding(padding: padding, child: child),
  );
}
