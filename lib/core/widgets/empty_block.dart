import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';

/// Empty result: icon in a soft navy circle, title, optional hint and action.
class EmptyBlock extends StatelessWidget {
  const EmptyBlock({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.action,
  });

  final String title;
  final String? message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s5, vertical: AppSpacing.s6),
    child: Column(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(color: AppColors.subtle, shape: BoxShape.circle),
          child: Icon(icon, size: 24, color: AppColors.primaryDeep),
        ),
        const SizedBox(height: AppSpacing.s3),
        Text(title, textAlign: TextAlign.center, style: AppTypography.bodySemiBold),
        if (message != null) ...[
          const SizedBox(height: AppSpacing.s1),
          Text(message!, textAlign: TextAlign.center, style: AppTypography.caption),
        ],
        if (action != null) ...[const SizedBox(height: AppSpacing.s4), action!],
      ],
    ),
  );
}
