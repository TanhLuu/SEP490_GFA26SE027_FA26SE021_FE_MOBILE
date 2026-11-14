import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/record_widgets.dart';

import 'business_home_row_tone.dart';

/// One row of "Việc cần theo dõi": tinted icon, label, saffron counter.
class BusinessHomeRow extends StatelessWidget {
  const BusinessHomeRow({
    super.key,
    required this.icon,
    required this.tone,
    required this.title,
    this.count,
    this.onTap,
  });
  final IconData icon;
  final BusinessHomeRowTone tone;
  final String title;
  final int? count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ink = switch (tone) {
      BusinessHomeRowTone.brand => AppColors.textSecondary,
      BusinessHomeRowTone.gold => AppColors.warning,
      BusinessHomeRowTone.success => AppColors.success,
    };
    return Semantics(
      button: onTap != null,
      label: count == null ? title : '$title: $count',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 58),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                SizedBox(width: 26, child: Icon(icon, size: 22, color: ink)),
                const SizedBox(width: 14),
                Expanded(child: Text(title, style: AppTypography.bodyLarge)),
                if (count != null) ...[
                  const SizedBox(width: AppSpacing.s2),
                  count! > 0 ? CountBadge(count!) : Text('$count', style: AppTypography.caption),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
