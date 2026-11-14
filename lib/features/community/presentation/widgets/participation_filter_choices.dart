import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../app/theme/app_colors.dart';

class CommunityParticipationViewFilterSection extends StatelessWidget {
  const CommunityParticipationViewFilterSection({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final Map<String, String> options;
  final String value;
  final void Function(String) onChanged;

  @override
  Widget build(BuildContext context) {
    final label = this.label;
    final options = this.options;
    final value = this.value;
    final onChanged = this.onChanged;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s3),
      child: Semantics(
        label: label,
        container: true,
        // Every choice in view (wrapping onto a second line when needed); nothing to swipe for.
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final entry in options.entries) ...[
              Semantics(
                button: true,
                selected: entry.key == value,
                child: Material(
                  color: entry.key == value ? AppColors.primary : AppColors.subtle,
                  shape: const StadiumBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: entry.key == value ? null : () => onChanged(entry.key),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                        child: Center(
                          widthFactor: 1,
                          child: Text(
                            entry.value,
                            style: AppTypography.bodySemiBold.copyWith(
                              fontSize: 14,
                              fontWeight: entry.key == value ? FontWeight.w600 : FontWeight.w500,
                              color: entry.key == value
                                  ? AppColors.onPrimary
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
