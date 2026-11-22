import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

import '../../../../app/theme/app_typography.dart';

class DiscoveryNewTag extends StatelessWidget {
  const DiscoveryNewTag({super.key});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(right: 8),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(color: AppColors.successSurface, borderRadius: AppRadius.pill),
    child: Text(
      'Mới',
      style: AppTypography.caption.copyWith(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        color: AppColors.successText,
      ),
    ),
  );
}
