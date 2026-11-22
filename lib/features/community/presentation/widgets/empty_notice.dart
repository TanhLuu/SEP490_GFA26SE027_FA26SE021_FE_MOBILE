import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

class EmptyNotice extends StatelessWidget {
  const EmptyNotice({super.key, required this.title, required this.message});
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
    padding: const EdgeInsets.all(AppSpacing.s6),
    decoration: BoxDecoration(color: AppColors.card, borderRadius: AppRadius.xl),
    child: Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(color: AppColors.primarySubtle, borderRadius: AppRadius.xl),
          child: Icon(Icons.explore_outlined, color: AppColors.primaryDeep, size: 30),
        ),
        const SizedBox(height: AppSpacing.s4),
        Semantics(
          header: true,
          child: Text(title, style: AppTypography.titleSmall, textAlign: TextAlign.center),
        ),
        const SizedBox(height: AppSpacing.s2),
        Text(message, style: AppTypography.bodyMedium, textAlign: TextAlign.center),
      ],
    ),
  );
}
