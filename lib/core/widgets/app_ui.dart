import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';

/// Shared building blocks of the BizConnect interface.

enum StatusTone { success, warning, danger, info, neutral }

/// Status pill: soft tinted fill, a dot in the tone color and a readable label. Meaning is
/// always carried by the label, never by color alone.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label, this.tone = StatusTone.neutral});

  final String label;
  final StatusTone tone;

  static Color colorOf(StatusTone tone) => switch (tone) {
    StatusTone.success => AppColors.success,
    StatusTone.warning => AppColors.warning,
    StatusTone.danger => AppColors.danger,
    StatusTone.info => AppColors.info,
    StatusTone.neutral => AppColors.textMuted,
  };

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

/// Fades content in while lifting it a few pixels, once, when it first appears.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({super.key, required this.child, this.delay = Duration.zero});
  final Widget child;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return child;
    final total = const Duration(milliseconds: 360) + delay;
    final start = delay.inMilliseconds / total.inMilliseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(start, 1, curve: Curves.easeOutCubic),
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 10 * (1 - t)), child: child),
      ),
      child: child,
    );
  }
}

/// Content card: white, 22px radius, soft two-layer shadow, an optional header (title,
/// description, trailing widget) above its children and actions.
class AppPanel extends StatelessWidget {
  const AppPanel({
    super.key,
    this.title,
    this.description,
    this.trailing,
    this.actions = const [],
    required this.children,
    this.padding = const EdgeInsets.fromLTRB(18, 16, 18, 18),
    this.onTap,
  });

  final String? title;
  final String? description;
  final Widget? trailing;
  final List<Widget> actions;
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final hasHeader = title != null || trailing != null;
    final body = Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasHeader)
            Padding(
              padding: EdgeInsets.only(
                bottom: children.isNotEmpty || actions.isNotEmpty ? AppSpacing.s3 : 0,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (title != null)
                          Semantics(
                            header: true,
                            child: Text(title!, style: AppTypography.titleSmall),
                          ),
                        if (description != null && description!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(description!, style: AppTypography.caption),
                          ),
                      ],
                    ),
                  ),
                  if (trailing != null) ...[const SizedBox(width: AppSpacing.s3), trailing!],
                ],
              ),
            ),
          ...spaced(children, AppSpacing.s3),
          if (actions.isNotEmpty) ...[
            if (children.isNotEmpty) const SizedBox(height: AppSpacing.s4),
            Wrap(spacing: AppSpacing.s2, runSpacing: AppSpacing.s2, children: actions),
          ],
        ],
      ),
    );
    return FadeSlideIn(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.xl,
            boxShadow: [AppColors.cardShadow, AppColors.cardShadowSoft],
          ),
          child: Material(
            type: MaterialType.transparency,
            borderRadius: AppRadius.xl,
            clipBehavior: Clip.antiAlias,
            child: onTap == null ? body : InkWell(onTap: onTap, child: body),
          ),
        ),
      ),
    );
  }
}

/// Page title block: gold eyebrow, title, optional status, description and actions.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.description,
    this.meta,
    this.actions = const [],
  });

  final String title;
  final String? eyebrow;
  final String? description;
  final Widget? meta;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.s4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (eyebrow != null) Text(eyebrow!.toUpperCase(), style: AppTypography.eyebrow),
        Semantics(header: true, child: Text(title, style: AppTypography.titleLarge)),
        if (meta != null) ...[const SizedBox(height: AppSpacing.s2), meta!],
        if (description != null && description!.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s1),
          Text(description!, style: AppTypography.bodyMedium),
        ],
        if (actions.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s3),
          Wrap(spacing: AppSpacing.s2, runSpacing: AppSpacing.s2, children: actions),
        ],
      ],
    ),
  );
}

/// Section heading between cards.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.s2, bottom: AppSpacing.s3),
    child: Row(
      children: [
        Expanded(
          child: Semantics(header: true, child: Text(title, style: AppTypography.titleMedium)),
        ),
        ?trailing,
      ],
    ),
  );
}

/// Empty result: icon in a soft navy circle, title, optional hint and action.
class EmptyBlock extends StatelessWidget {
  const EmptyBlock({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.action,
  });

  final String title;
  final String? message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s5, vertical: AppSpacing.s6),
    child: Column(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: const BoxDecoration(color: AppColors.subtle, shape: BoxShape.circle),
          child: Icon(icon, size: 24, color: AppColors.primaryDeep),
        ),
        const SizedBox(height: AppSpacing.s3),
        Text(title, textAlign: TextAlign.center, style: AppTypography.bodySemiBold),
        if (message != null) ...[
          const SizedBox(height: AppSpacing.s1),
          Text(message!, textAlign: TextAlign.center, style: AppTypography.caption),
        ],
        if (action != null) ...[const SizedBox(height: AppSpacing.s4), action!],
      ],
    ),
  );
}

/// Square icon tile used in rows and quick actions.
class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.size = 40, this.gold = false});
  final IconData icon;
  final double size;
  final bool gold;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: gold ? AppColors.accentSurface : AppColors.subtle,
      borderRadius: AppRadius.md,
    ),
    child: Icon(
      icon,
      size: size * 0.5,
      color: gold ? AppColors.accentStrong : AppColors.primaryDeep,
    ),
  );
}

/// Tappable row: icon tile, title, subtitle, chevron.
class NavRow extends StatelessWidget {
  const NavRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: AppRadius.lg,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s1),
        child: Row(
          children: [
            IconTile(icon),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.bodySemiBold),
                  if (subtitle != null) Text(subtitle!, style: AppTypography.caption),
                ],
              ),
            ),
            trailing ??
                (onTap == null
                    ? const SizedBox.shrink()
                    : const Icon(Icons.chevron_right, color: AppColors.textPlaceholder)),
          ],
        ),
      ),
    ),
  );
}

/// Pill-shaped choice used for sub-sections and filters (selected: navy fill).
class PillChoice extends StatelessWidget {
  const PillChoice({super.key, required this.label, required this.selected, this.onTap});
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? AppColors.primary : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.pill,
        side: BorderSide(color: selected ? AppColors.primary : AppColors.borderStrong),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: selected ? null : onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          child: Text(
            label,
            style: AppTypography.caption.copyWith(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? AppColors.onPrimary : AppColors.textStrong,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Inserts [gap] between consecutive widgets.
List<Widget> spaced(List<Widget> children, double gap) => [
  for (var i = 0; i < children.length; i++) ...[if (i > 0) SizedBox(height: gap), children[i]],
];
