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

/// Content card: surface, 22px radius, hairline border and a soft shadow, an optional header (title,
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
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.xl,
            border: Border.all(color: AppColors.border),
            boxShadow: [AppColors.cardShadow],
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
          decoration: BoxDecoration(color: AppColors.subtle, shape: BoxShape.circle),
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
                    : Icon(Icons.chevron_right, color: AppColors.textPlaceholder)),
          ],
        ),
      ),
    ),
  );
}

/// Pill-shaped choice used for sub-sections and filters (selected: soft cobalt fill).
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
      color: selected ? AppColors.primarySubtle : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.pill,
        side: BorderSide(color: selected ? AppColors.primarySubtle : AppColors.border),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: selected ? null : onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          // Sized by its label, also inside a Wrap that offers the full width.
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: AppTypography.caption.copyWith(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? AppColors.primaryDeep : AppColors.textStrong,
              ),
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
                  constraints: const BoxConstraints(minHeight: 44),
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

/// An active filter shown under the search field; tapping it removes the filter.
typedef FilterToken = ({String label, VoidCallback onRemove});

/// One compact row for searching and filtering a list: the page's own search field, a "Lọc"
/// button showing how many filters are on, and the active filters as removable tokens.
class FilterBar extends StatelessWidget {
  const FilterBar({
    super.key,
    required this.search,
    this.onOpenFilters,
    this.tokens = const [],
    this.onClearAll,
  });

  final Widget search;
  final VoidCallback? onOpenFilters;
  final List<FilterToken> tokens;
  final VoidCallback? onClearAll;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        children: [
          Expanded(child: search),
          if (onOpenFilters != null) ...[
            const SizedBox(width: AppSpacing.s2),
            Semantics(
              button: true,
              label: tokens.isEmpty ? 'Bộ lọc' : 'Bộ lọc, ${tokens.length} đang bật',
              excludeSemantics: true,
              child: Material(
                color: AppColors.textPrimary,
                borderRadius: AppRadius.lg,
                child: InkWell(
                  borderRadius: AppRadius.lg,
                  onTap: onOpenFilters,
                  child: SizedBox(
                    height: 50,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.tune_rounded, size: 19, color: AppColors.scaffold),
                          const SizedBox(width: 6),
                          Text(
                            'Lọc',
                            style: AppTypography.bodySemiBold.copyWith(color: AppColors.scaffold),
                          ),
                          if (tokens.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            CountBadge(tokens.length),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
      if (tokens.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s2),
          child: Wrap(
            spacing: AppSpacing.s2,
            runSpacing: AppSpacing.s2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final token in tokens)
                Semantics(
                  button: true,
                  label: 'Bỏ lọc ${token.label}',
                  excludeSemantics: true,
                  child: Material(
                    color: AppColors.primarySubtle,
                    shape: const StadiumBorder(),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: token.onRemove,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              token.label,
                              style: AppTypography.caption.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryDeep,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(Icons.close_rounded, size: 16, color: AppColors.primaryDeep),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              if (onClearAll != null && tokens.length > 1)
                TextButton(onPressed: onClearAll, child: const Text('Xóa lọc')),
            ],
          ),
        ),
    ],
  );
}

/// Saffron counter (unread items, active filters, pending tasks).
class CountBadge extends StatelessWidget {
  const CountBadge(this.count, {super.key});
  final int count;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 20),
    height: 20,
    padding: const EdgeInsets.symmetric(horizontal: 5),
    alignment: Alignment.center,
    decoration: BoxDecoration(color: AppColors.accent, borderRadius: AppRadius.pill),
    child: Text(
      count > 99 ? '99+' : '$count',
      style: AppTypography.caption.copyWith(
        fontSize: 11,
        height: 1,
        fontWeight: FontWeight.w700,
        color: AppColors.onAccent,
      ),
    ),
  );
}

/// Bottom sheet holding a list's filters: title with "Đặt lại", the filter controls, "Áp dụng".
/// [builder] gets the sheet's `setState` so controls update while it is open. Returns whether
/// the person applied the filters (false when the sheet was dismissed).
Future<bool> showFilterSheet(
  BuildContext context, {
  required Widget Function(BuildContext context, StateSetter setState) builder,
  VoidCallback? onReset,
  String title = 'Bộ lọc',
}) async {
  final applied = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setState) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.s5,
            0,
            AppSpacing.s5,
            AppSpacing.s5 + MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(title, style: AppTypography.titleLarge.copyWith(fontSize: 22)),
                    ),
                    if (onReset != null)
                      TextButton(onPressed: () => setState(onReset), child: const Text('Đặt lại')),
                  ],
                ),
                const SizedBox(height: AppSpacing.s4),
                builder(sheetContext, setState),
                const SizedBox(height: AppSpacing.s2),
                FilledButton(
                  onPressed: () => Navigator.of(sheetContext).pop(true),
                  child: const Text('Áp dụng'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  return applied ?? false;
}

/// Label above a group of controls inside a filter sheet.
class FilterGroup extends StatelessWidget {
  const FilterGroup({super.key, required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.s5),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: AppTypography.label.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: AppSpacing.s2),
        child,
      ],
    ),
  );
}
