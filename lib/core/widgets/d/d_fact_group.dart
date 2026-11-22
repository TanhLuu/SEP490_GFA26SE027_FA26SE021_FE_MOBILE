import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_typography.dart';
import 'd_list_helpers.dart';

/// Facts grouped on one quiet fill, parted by inset hairlines.
class DFactGroup extends StatelessWidget {
  const DFactGroup(this.facts, {super.key});
  final List<DFact> facts;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.card,
    borderRadius: AppRadius.xl,
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (final (index, fact) in facts.indexed) ...[
          if (index > 0) Divider(height: 1, indent: 54, color: AppColors.border),
          InkWell(
            onTap: fact.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Row(
                children: [
                  Icon(fact.icon, size: 22, color: AppColors.textPrimary),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(fact.label, style: AppTypography.caption),
                        const SizedBox(height: 2),
                        Text(
                          fact.value,
                          style: AppTypography.bodyLarge.copyWith(
                            color: fact.onTap == null ? null : AppColors.link,
                            fontWeight: fact.onTap == null ? null : FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (fact.onTap != null)
                    Icon(Icons.chevron_right_rounded, color: AppColors.textPlaceholder),
                ],
              ),
            ),
          ),
        ],
      ],
    ),
  );
}
