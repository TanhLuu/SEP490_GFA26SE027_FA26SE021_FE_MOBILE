import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import 'app_ui_helpers.dart';
import 'count_badge.dart';
import 'app_ui_filter_bar_section.dart';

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
      if (tokens.isNotEmpty) AppUiFilterBarSection(tokens: tokens, onClearAll: onClearAll),
    ],
  );
}
