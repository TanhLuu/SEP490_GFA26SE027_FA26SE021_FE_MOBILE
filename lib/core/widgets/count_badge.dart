import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';

import '../../app/theme/app_typography.dart';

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
