import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import 'app_ui.dart';
import 'brand_surface.dart';

/// A compact introduction for a feature, using the same animated brand surface as Home.
class FeatureShowcase extends StatelessWidget {
  const FeatureShowcase({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.eyebrow,
  });
  final String title, description, eyebrow;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.s5),
    child: FadeSlideIn(
      child: BrandSurface(
        repeat: false,
        padding: const EdgeInsets.all(AppSpacing.s5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.s2),
                  decoration: BoxDecoration(
                    color: AppColors.inverseBorder,
                    borderRadius: AppRadius.md,
                  ),
                  child: Icon(icon, size: 22, color: AppColors.accentOnDark),
                ),
                const SizedBox(width: AppSpacing.s3),
                Expanded(
                  child: Text(
                    eyebrow.toUpperCase(),
                    style: AppTypography.eyebrow.copyWith(
                      color: AppColors.textInverseMuted,
                      letterSpacing: 1.4,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s4),
            Semantics(
              header: true,
              child: Text(
                title,
                style: AppTypography.brandTitle.copyWith(
                  fontSize: 25,
                  height: 1.2,
                  color: AppColors.textInverse,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s2),
            Text(
              description,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textInverseMuted,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Illustrated navigation card with staggered entry and a responsive press animation.
class FeatureLinkCard extends StatefulWidget {
  const FeatureLinkCard({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.onTap,
    this.gold = false,
    this.vertical = false,
    this.delay = Duration.zero,
    this.trailing,
  });
  final String title, description;
  final IconData icon;
  final VoidCallback onTap;
  final bool gold, vertical;
  final Duration delay;
  final Widget? trailing;

  @override
  State<FeatureLinkCard> createState() => _FeatureLinkCardState();
}

class _FeatureLinkCardState extends State<FeatureLinkCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final duration = Duration(milliseconds: reduced ? 0 : 200);
    final ink = widget.gold ? AppColors.accentStrong : AppColors.primaryDeep;
    final tint = widget.gold ? AppColors.accentSurface : AppColors.primarySubtle;
    final symbol = AnimatedRotation(
      turns: _pressed && !reduced ? -.035 : 0,
      duration: duration,
      child: Container(
        width: AppSpacing.s12,
        height: AppSpacing.s12,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [tint, tint.withValues(alpha: .45)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: AppRadius.lg,
          border: Border.all(color: ink.withValues(alpha: .15)),
        ),
        child: Icon(widget.icon, color: ink, size: 25),
      ),
    );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.title,
          style: AppTypography.bodySemiBold.copyWith(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.s1),
        Text(widget.description, style: AppTypography.caption.copyWith(height: 1.5)),
      ],
    );
    final arrow = AnimatedSlide(
      offset: _pressed && !reduced ? const Offset(.16, -.16) : Offset.zero,
      duration: duration,
      child: Icon(Icons.north_east_rounded, size: 18, color: AppColors.textMuted),
    );
    return FadeSlideIn(
      delay: widget.delay,
      child: AnimatedScale(
        scale: _pressed && !reduced ? .975 : 1,
        duration: duration,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: AppRadius.xl,
            boxShadow: [AppColors.cardShadow, AppColors.cardShadowSoft],
          ),
          child: Material(
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.xl,
              side: BorderSide(color: _pressed ? ink.withValues(alpha: .5) : AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onTap,
              onHighlightChanged: (value) => setState(() => _pressed = value),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s4),
                child: widget.vertical
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [symbol, const Spacer(), arrow]),
                          const SizedBox(height: AppSpacing.s4),
                          words,
                          if (widget.trailing != null) ...[
                            const SizedBox(height: AppSpacing.s2),
                            widget.trailing!,
                          ],
                        ],
                      )
                    : Row(
                        children: [
                          symbol,
                          const SizedBox(width: AppSpacing.s4),
                          Expanded(child: words),
                          const SizedBox(width: AppSpacing.s2),
                          widget.trailing ?? arrow,
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
