import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';

/// Segmented control: equal-width options on a tinted track, the chosen one raised on a surface.
class SegmentedChoice<T> extends StatelessWidget {
  const SegmentedChoice({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: AppColors.subtle, borderRadius: AppRadius.lg),
    child: Row(
      children: [
        for (final (value, label) in options)
          Expanded(
            child: Semantics(
              button: true,
              selected: value == selected,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: value == selected ? null : () => onChanged(value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: value == selected
                        ? (AppColors.isDark ? AppColors.primaryContainer : AppColors.surface)
                        : Colors.transparent,
                    borderRadius: AppRadius.md,
                    boxShadow: value == selected ? [AppColors.cardShadow] : null,
                  ),
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: AppTypography.bodySemiBold.copyWith(
                      fontSize: 13.5,
                      fontWeight: value == selected ? FontWeight.w700 : FontWeight.w500,
                      color: value == selected ? AppColors.textPrimary : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
