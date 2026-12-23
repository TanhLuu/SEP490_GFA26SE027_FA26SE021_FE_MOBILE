import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_radius.dart';
import 'd_row_surface.dart';

/// A block of content on the quiet fill with rounded corners (design D), in place of a raised card.
class DQuietBox extends StatelessWidget {
  const DQuietBox({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.xl,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: DOnSheet(child: child),
    ),
  );
}
