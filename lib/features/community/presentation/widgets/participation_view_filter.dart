import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../app/theme/app_colors.dart';

import 'community_participation_view_filter_section.dart';

/// Server-side list views; a changed value is used to reset the owning paged list.
class ParticipationViewFilter extends StatelessWidget {
  const ParticipationViewFilter({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });
  final String label, value;
  final Map<String, String> options;
  final ValueChanged<String> onChanged;
  // Long names (associations) or many choices fold into one pill that opens a list.
  bool get _folded =>
      options.length > 7 || options.values.any((label) => label.characters.length > 26);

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
  // The views as a row of quiet pills (design D); the chosen one is green.
  Widget build(BuildContext context) => _folded
      ? Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.s3),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              button: true,
              label: label,
              child: Material(
                color: value.isEmpty ? AppColors.subtle : AppColors.primary,
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _choose(context),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 9, 12, 9),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            options[value] ?? label,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodySemiBold.copyWith(
                              fontSize: 14,
                              color: value.isEmpty ? AppColors.textPrimary : AppColors.onPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.expand_more_rounded,
                          size: 18,
                          color: value.isEmpty ? AppColors.textPrimary : AppColors.onPrimary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        )
      : CommunityParticipationViewFilterSection(
          label: label,
          options: options,
          value: value,
          onChanged: onChanged,
        );
}
