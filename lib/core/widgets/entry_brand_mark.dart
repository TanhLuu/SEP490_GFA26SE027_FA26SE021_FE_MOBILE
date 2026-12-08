import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';

/// Shared BC identity for sign-in and session restoration, matching Web and the launcher.
class EntryBrandMark extends StatelessWidget {
  const EntryBrandMark({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'BizConnect',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipOval(
          child: Image.asset(
            'assets/branding/bizconnect-symbol.png',
            width: 44,
            height: 44,
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          'BizConnect',
          style: AppTypography.brandTitle.copyWith(
            fontSize: 22,
            height: 1,
            letterSpacing: -0.5,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    ),
  );
}
