import '../../../../app/theme/app_colors.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_typography.dart';

/// A small translucent pill on the association card.
class MembershipCardPill extends StatelessWidget {
  const MembershipCardPill({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.isDark ? AppColors.onBrandFill : AppColors.pick,
    shape: const StadiumBorder(),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Text(
          label,
          style: AppTypography.caption.copyWith(
            color: AppColors.isDark ? Colors.white : AppColors.pickInk,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );
}
