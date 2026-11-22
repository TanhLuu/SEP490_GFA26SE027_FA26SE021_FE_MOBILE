import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';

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
