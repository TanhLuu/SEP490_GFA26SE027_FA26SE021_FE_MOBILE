import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../app/theme/app_colors.dart';

/// Server-side list views; a changed value is used to reset the owning paged list.
/// A filter as one drop-down pill: it shows the current choice and opens the list of choices.
/// A filter left on "all" (empty value) is quiet; a narrowed one is green. Several filters of a page
/// go side by side in one [FilterPillRow]; on its own it takes the page width's left edge.
class ParticipationViewFilter extends StatelessWidget {
  const ParticipationViewFilter({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.standalone = true,
  });
  final String label, value;
  final Map<String, String> options;
  final ValueChanged<String> onChanged;

  /// False inside a [FilterPillRow], which provides the spacing.
  final bool standalone;

  Future<void> _choose(BuildContext context) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * .7),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Text(label, style: AppTypography.titleMedium),
            const SizedBox(height: 8),
            for (final entry in options.entries)
              InkWell(
                onTap: () => Navigator.pop(sheet, entry.key),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: AppColors.border)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            entry.value,
                            style: AppTypography.bodyLarge.copyWith(
                              fontWeight: entry.key == value ? FontWeight.w600 : null,
                              color: entry.key == value ? AppColors.primary : null,
                            ),
                          ),
                        ),
                        if (entry.key == value) Icon(Icons.check_rounded, color: AppColors.primary),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    if (picked != null && picked != value) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final pill = FilterPill(
      label: options[value] ?? label,
      semanticLabel: '$label: ${options[value] ?? label}',
      active: value.isNotEmpty,
      trailing: Icons.expand_more_rounded,
      onTap: () => _choose(context),
    );
    if (!standalone) return pill;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s3),
      child: Align(alignment: Alignment.centerLeft, child: pill),
    );
  }
}

/// Several filters of one page on a single line; it scrolls sideways when they do not fit.
class FilterPillRow extends StatelessWidget {
  const FilterPillRow({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.s3),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0) const SizedBox(width: 8),
            child,
          ],
        ],
      ),
    ),
  );
}

/// The pill shared by drop-down filters and on/off filters (for example "Chưa đọc").
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
    this.trailing,
    this.semanticLabel,
  });
  final String label;
  final bool active;
  final VoidCallback onTap;
  final IconData? trailing;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final ink = active ? AppColors.onPrimary : AppColors.textPrimary;
    return Semantics(
      button: true,
      selected: active,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: Material(
        color: active ? AppColors.primary : AppColors.subtle,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, maxWidth: 260),
            child: Padding(
              padding: EdgeInsets.fromLTRB(14, 10, trailing == null ? 14 : 10, 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySemiBold.copyWith(fontSize: 14, color: ink),
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 2),
                    Icon(trailing, size: 18, color: ink),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
