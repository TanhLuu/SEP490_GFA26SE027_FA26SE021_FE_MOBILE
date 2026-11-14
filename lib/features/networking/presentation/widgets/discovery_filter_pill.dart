import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

/// A filter as a pill: tap to choose, × to clear once set.
class DiscoveryFilterPill extends StatelessWidget {
  const DiscoveryFilterPill({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    required this.onClear,
  });
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final foreground = active ? AppColors.onPrimary : AppColors.textPrimary;
    return Material(
      color: active ? AppColors.primary : AppColors.subtle,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(14, 9, active ? 6 : 14, 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: foreground),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySemiBold.copyWith(fontSize: 14, color: foreground),
                ),
              ),
              if (active)
                InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onClear,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(Icons.close_rounded, size: 16, color: foreground),
                  ),
                )
              else ...[
                const SizedBox(width: 2),
                Icon(Icons.expand_more_rounded, size: 18, color: foreground),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
