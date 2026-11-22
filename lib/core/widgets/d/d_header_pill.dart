import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';

import '../../../app/theme/app_typography.dart';

/// The page's add action in the header: a green pill with a plus; greyed while unavailable.
class DHeaderPill extends StatelessWidget {
  const DHeaderPill({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final foreground = enabled ? AppColors.onPrimary : AppColors.textPlaceholder;
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Material(
        color: enabled ? AppColors.primary : AppColors.subtle,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 5, 12, 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_rounded, size: 16, color: foreground),
                const SizedBox(width: 3),
                Text(
                  label,
                  style: AppTypography.bodySemiBold.copyWith(fontSize: 13, color: foreground),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
