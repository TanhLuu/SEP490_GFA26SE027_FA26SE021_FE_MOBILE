import 'status_palette.dart';
import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';

import '../../app/theme/app_typography.dart';
import 'status_tone.dart';

/// Status pill: soft tinted fill, a dot in the tone color and a readable label. Meaning is
/// always carried by the label, never by color alone.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label, this.tone = StatusTone.neutral});

  final String label;
  final StatusTone tone;

  static Color colorOf(StatusTone tone) => statusDotColor(tone);

  static (Color fill, Color text) _palette(StatusTone tone) => switch (tone) {
    StatusTone.success => (AppColors.successSurface, AppColors.successText),
    StatusTone.warning => (AppColors.warningSurface, AppColors.warningText),
    StatusTone.danger => (AppColors.dangerSurface, AppColors.dangerAction),
    StatusTone.info => (AppColors.infoSurface, AppColors.primaryDeep),
    StatusTone.neutral => (AppColors.secondary, AppColors.textStrong),
  };

  @override
  Widget build(BuildContext context) {
    final (fill, text) = _palette(tone);
    return DecoratedBox(
      decoration: BoxDecoration(color: fill, borderRadius: AppRadius.pill),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: colorOf(tone), shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: text,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
