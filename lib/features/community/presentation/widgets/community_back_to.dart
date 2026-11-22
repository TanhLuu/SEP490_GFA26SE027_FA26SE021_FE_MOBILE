import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

import '../../../../app/theme/app_typography.dart';

/// A Back control showing where it returns: a chevron and the place's name.
class CommunityBackTo extends StatelessWidget {
  const CommunityBackTo({super.key, required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Semantics(
      button: true,
      label: 'Quay lại $label',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: AppRadius.md,
        onTap: () => Navigator.of(context).maybePop(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 10, 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.chevron_left_rounded, size: 30, color: AppColors.textPrimary),
              Text(label, style: AppTypography.bodyLarge.copyWith(fontSize: 17)),
            ],
          ),
        ),
      ),
    ),
  );
}
