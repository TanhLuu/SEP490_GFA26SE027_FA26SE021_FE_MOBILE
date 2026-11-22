import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';

import '../../../app/theme/app_typography.dart';

/// A row of a quiet action list (e.g. "Hủy lịch hẹn"): label in the link or danger color.
class DActionRow extends StatelessWidget {
  const DActionRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = onTap == null
        ? AppColors.textPlaceholder
        : danger
        ? AppColors.dangerAction
        : AppColors.link;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label, style: AppTypography.bodySemiBold.copyWith(color: color)),
            ),
          ],
        ),
      ),
    );
  }
}
