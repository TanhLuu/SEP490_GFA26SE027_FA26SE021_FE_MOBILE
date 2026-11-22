import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

class CompanyRow extends StatelessWidget {
  const CompanyRow({super.key, required this.title, required this.onTap, this.last = false});
  final String title;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 54),
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(title, style: AppTypography.bodyLarge.copyWith(fontSize: 17))),
          Icon(Icons.chevron_right_rounded, color: AppColors.textPlaceholder),
        ],
      ),
    ),
  );
}
