import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

import '../../../../app/theme/app_typography.dart';

/// A filled search line that opens the post list with its search and filters.
class DiscoveryMarketSearch extends StatelessWidget {
  const DiscoveryMarketSearch({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Tìm bài đăng, sản phẩm hoặc ngành',
    excludeSemantics: true,
    child: Material(
      color: AppColors.subtle,
      borderRadius: AppRadius.md,
      child: InkWell(
        borderRadius: AppRadius.md,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              Icon(Icons.search_rounded, size: 20, color: AppColors.textMuted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Sản phẩm, ngành hoặc bài đăng',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyLarge.copyWith(color: AppColors.textPlaceholder),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
