import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/surface_motion.dart';

/// A membership drawn as a warm champagne pass, a perforated tear line with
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

  /// Extra lines on the membership band under the association name.
  final List<Widget> band;
  final Widget stub;

  /// The stub uses the warm membership color (home) instead of the card surface.
  final bool stubOnBrand;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final brand = AppColors.membershipGradient.last;
    final pass = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SurfaceSheen(
          strength: AppColors.isDark ? .14 : .28,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: AppColors.membershipGradient,
              ),
            ),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: AppSpacing.s3,
                  runSpacing: AppSpacing.s2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'THẺ HỘI VIÊN',
                      style: AppTypography.eyebrow.copyWith(
                        color: AppColors.membershipMuted,
                        letterSpacing: 2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: active ? AppColors.successSurface : AppColors.membershipBorder,
                        borderRadius: AppRadius.pill,
                      ),
                      child: Text(
                        statusLabel,
                        style: AppTypography.caption.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: active ? AppColors.successText : AppColors.membershipInk,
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
                    color: AppColors.membershipInk,
                  ),
                ),
                ...band,
              ],
            ),
          ),
        ),
        _TearLine(top: brand, bottom: stubOnBrand ? AppColors.membershipFooter : AppColors.surface),
        if (stubOnBrand)
          ColoredBox(
            color: AppColors.membershipFooter,
            child: DefaultTextStyle.merge(
              style: TextStyle(color: AppColors.membershipInk),
              child: IconTheme.merge(
                data: IconThemeData(color: AppColors.membershipInk),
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
      child: _PassEntrance(
        child: TouchTilt(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.xl,
              border: Border.all(color: AppColors.membershipBorder),
              boxShadow: [AppColors.cardShadowSoft],
            ),
            child: Material(
              type: MaterialType.transparency,
              borderRadius: AppRadius.xl,
              clipBehavior: Clip.antiAlias,
              child: onTap == null ? pass : InkWell(onTap: onTap, child: pass),
            ),
          ),
        ),
      ),
    );
  }
}

class _PassEntrance extends StatelessWidget {
  const _PassEntrance({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (_, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(offset: Offset(0, 12 * (1 - value)), child: child),
      ),
    );
  }
}

/// Two facts side by side on the membership band ("Gói hội viên", "Hiệu lực đến").
class PassFacts extends StatelessWidget {
  const PassFacts(this.facts, {super.key});
  final List<(String label, String value)> facts;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.s4),
    child: LayoutBuilder(
      builder: (context, bounds) {
        final stacked = bounds.maxWidth < 280 || MediaQuery.textScalerOf(context).scale(14) > 18;
        return Wrap(
          spacing: AppSpacing.s4,
          runSpacing: AppSpacing.s3,
          children: [
            for (final (label, value) in facts)
              SizedBox(
                width: stacked ? bounds.maxWidth : (bounds.maxWidth - AppSpacing.s4) / 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: AppTypography.caption.copyWith(color: AppColors.membershipMuted),
                    ),
                    const SizedBox(height: AppSpacing.s1),
                    Text(
                      value,
                      style: AppTypography.bodySemiBold.copyWith(
                        color: AppColors.membershipInk,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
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
        dash: AppColors.membershipBorder,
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
