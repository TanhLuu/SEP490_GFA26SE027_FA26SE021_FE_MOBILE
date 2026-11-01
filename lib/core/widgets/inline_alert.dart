import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';

enum AlertTone { info, success, warning, danger }

/// Inline banner: a soft tinted block with a tone icon. Tone is carried by the icon and the
/// text, never by color alone, and the message is announced as a live region.
class InlineAlert extends StatelessWidget {
  const InlineAlert({
    super.key,
    required this.message,
    this.tone = AlertTone.info,
    this.title,
    this.action,
  });

  final String message;
  final AlertTone tone;
  final String? title;
  final Widget? action;

  static Color colorOf(AlertTone tone) => switch (tone) {
    AlertTone.info => AppColors.info,
    AlertTone.success => AppColors.success,
    AlertTone.warning => AppColors.warning,
    AlertTone.danger => AppColors.danger,
  };

  @override
  Widget build(BuildContext context) {
    final (fill, ink, icon) = switch (tone) {
      AlertTone.info => (AppColors.infoSurface, AppColors.primaryDeep, Icons.info_outline_rounded),
      AlertTone.success => (
        AppColors.successSurface,
        AppColors.successText,
        Icons.check_circle_outline_rounded,
      ),
      AlertTone.warning => (
        AppColors.warningSurface,
        AppColors.warningText,
        Icons.warning_amber_rounded,
      ),
      AlertTone.danger => (
        AppColors.dangerSurface,
        AppColors.dangerAction,
        Icons.error_outline_rounded,
      ),
    };
    return Semantics(
      liveRegion: true,
      container: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s1),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fill,
            border: Border(left: BorderSide(color: ink, width: 2)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(icon, size: 19, color: ink),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (title != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            title!,
                            style: AppTypography.bodySemiBold.copyWith(fontSize: 14, color: ink),
                          ),
                        ),
                      Text(
                        message,
                        style: AppTypography.bodyMedium.copyWith(
                          fontSize: 13.5,
                          height: 20 / 13.5,
                          color: AppColors.textStrong,
                        ),
                      ),
                      if (action != null) ...[const SizedBox(height: AppSpacing.s2), action!],
                    ],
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
