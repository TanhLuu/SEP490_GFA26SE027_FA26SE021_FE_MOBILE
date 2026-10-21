import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

/// A membership drawn as a pass: the association on a cobalt band, a perforated tear line with
/// side notches, then the [stub] (facts and actions). With [onTap] the whole pass opens it.
class MembershipPass extends StatelessWidget {
  const MembershipPass({
    super.key,
    required this.associationName,
    required this.statusLabel,
    required this.active,
    this.band = const [],
    required this.stub,
    this.stubOnBrand = false,
    this.onTap,
  });

  final String associationName;
  final String statusLabel;

  /// An active membership shows its status on saffron; others on a quiet chip.
  final bool active;

  /// Extra lines on the cobalt band under the association name.
  final List<Widget> band;
  final Widget stub;

  /// The stub continues the cobalt band (home) instead of sitting on the card surface.
  final bool stubOnBrand;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final brand = AppColors.inverse;
    final pass = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: brand,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'THẺ HỘI VIÊN',
                      style: AppTypography.eyebrow.copyWith(
                        color: AppColors.textInverseMuted,
                        letterSpacing: 2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: active ? AppColors.accent : AppColors.inverseBorder,
                      borderRadius: AppRadius.pill,
                    ),
                    child: Text(
                      statusLabel,
                      style: AppTypography.caption.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: active ? AppColors.onAccent : AppColors.textInverse,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s3),
              Text(
                associationName,
                style: AppTypography.titleLarge.copyWith(
                  fontSize: 22,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textInverse,
                ),
              ),
              ...band,
            ],
          ),
        ),
        _TearLine(top: brand, bottom: stubOnBrand ? brand : AppColors.surface),
        if (stubOnBrand)
          ColoredBox(
            color: brand,
            child: DefaultTextStyle.merge(
              style: TextStyle(color: AppColors.textInverse),
              child: IconTheme.merge(
                data: IconThemeData(color: AppColors.textInverse),
                child: stub,
              ),
            ),
          )
        else
          stub,
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.xl,
          border: stubOnBrand ? null : Border.all(color: AppColors.border),
          boxShadow: [AppColors.cardShadowSoft],
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: AppRadius.xl,
          clipBehavior: Clip.antiAlias,
          child: onTap == null ? pass : InkWell(onTap: onTap, child: pass),
        ),
      ),
    );
  }
}

/// Two facts side by side on the cobalt band ("Gói hội viên", "Hiệu lực đến").
class PassFacts extends StatelessWidget {
  const PassFacts(this.facts, {super.key});
  final List<(String label, String value)> facts;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.s4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (label, value) in facts)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTypography.caption.copyWith(color: AppColors.textInverseMuted),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: AppTypography.bodySemiBold.copyWith(
                    fontSize: 15,
                    color: AppColors.textInverse,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

/// The perforation between band and stub: a dashed line with a round notch cut on each side.
class _TearLine extends StatelessWidget {
  const _TearLine({required this.top, required this.bottom});
  final Color top;
  final Color bottom;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 22,
    child: CustomPaint(
      painter: _TearPainter(
        top: top,
        bottom: bottom,
        notch: AppColors.scaffold,
        dash: bottom == top
            ? AppColors.textInverse.withValues(alpha: 0.35)
            : const Color(0x00000000),
      ),
    ),
  );
}

class _TearPainter extends CustomPainter {
  _TearPainter({required this.top, required this.bottom, required this.notch, required this.dash});
  final Color top;
  final Color bottom;
  final Color notch;
  final Color dash;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, mid), Paint()..color = top);
    canvas.drawRect(Rect.fromLTWH(0, mid, size.width, size.height - mid), Paint()..color = bottom);
    final line = Paint()
      ..color = dash
      ..strokeWidth = 1.6;
    for (double x = 20; x < size.width - 20; x += 10) {
      canvas.drawLine(Offset(x, mid), Offset(x + 5, mid), line);
    }
    final hole = Paint()..color = notch;
    canvas.drawCircle(Offset(0, mid), 11, hole);
    canvas.drawCircle(Offset(size.width, mid), 11, hole);
  }

  @override
  bool shouldRepaint(_TearPainter old) =>
      old.top != top || old.bottom != bottom || old.notch != notch || old.dash != dash;
}
