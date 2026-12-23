import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';

/// A small count on a tool's icon; nothing when there is nothing to do.
class CountBadge extends StatelessWidget {
  const CountBadge({super.key, required this.count, required this.label});
  final int count;

  /// What is counted, read out after the number ("gợi ý mới").
  final String label;

  @override
  Widget build(BuildContext context) => count == 0
      ? const SizedBox.shrink()
      : Semantics(
          label: '$count $label',
          child: Container(
            constraints: const BoxConstraints(minWidth: 20),
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(color: AppColors.danger, borderRadius: AppRadius.pill),
            child: Text(
              count > 99 ? '99+' : '$count',
              textAlign: TextAlign.center,
              style: AppTypography.caption.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        );
}
