import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_models.dart';

import '../networking_paths.dart';

class DiscoveryPartnerSuggestionContent extends StatelessWidget {
  const DiscoveryPartnerSuggestionContent({super.key, required this.item});

  final RecommendedCompany item;

  @override
  Widget build(BuildContext context) {
    final item = this.item;
    return Material(
      color: AppColors.surface,
      borderRadius: AppRadius.md,
      child: InkWell(
        borderRadius: AppRadius.md,
        onTap: () => context.push(networkingNeedPath(item.relatedPost!.id)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Bài liên quan', style: AppTypography.caption),
                    Text(item.relatedPost!.title, style: AppTypography.bodySemiBold),
                    if (item.relatedPost?.specification case final specification?)
                      Text('Quy cách: $specification', style: AppTypography.caption),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: AppColors.textPlaceholder),
            ],
          ),
        ),
      ),
    );
  }
}
