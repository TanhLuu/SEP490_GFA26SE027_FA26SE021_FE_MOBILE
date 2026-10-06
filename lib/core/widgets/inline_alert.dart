import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';

enum AlertTone { info, success, warning, danger }

/// Inline banner for form-level feedback. Tone is conveyed by icon and text, not color alone, and
/// the message is announced to screen readers as a live region.
class InlineAlert extends StatelessWidget {
  const InlineAlert({super.key, required this.message, this.tone = AlertTone.info, this.action});

  final String message;
  final AlertTone tone;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (tone) {
      AlertTone.info => (AppColors.info, Icons.info_outline),
      AlertTone.success => (AppColors.success, Icons.check_circle_outline),
      AlertTone.warning => (AppColors.warning, Icons.warning_amber_outlined),
      AlertTone.danger => (AppColors.danger, Icons.error_outline),
    };
    return Semantics(
      liveRegion: true,
      container: true,
      // Rounded corners require a uniform border, so the tone stripe is a child, not a BorderSide.
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.md,
          border: Border.all(color: AppColors.border),
        ),
        child: ClipRRect(
          borderRadius: AppRadius.md,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ColoredBox(color: color, child: const SizedBox(width: 4)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.s3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, color: color, size: 20),
                        const SizedBox(width: AppSpacing.s2),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(message, style: AppTypography.bodyMedium),
                              if (action != null) ...[
                                const SizedBox(height: AppSpacing.s1),
                                action!,
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
