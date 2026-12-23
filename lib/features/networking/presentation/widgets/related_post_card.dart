import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_models.dart';

import '../networking_paths.dart';
import 'business_trade_details.dart';

class RelatedPostCard extends StatelessWidget {
  const RelatedPostCard({super.key, required this.post, required this.tenantId});
  final String tenantId;

  final RelatedPost post;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: AppRadius.md,
      child: InkWell(
        borderRadius: AppRadius.md,
        onTap: () => context.push(networkingNeedPath(post.id, tenantId: tenantId)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Bài của đối tác', style: AppTypography.caption),
                    Text(post.title, style: AppTypography.bodySemiBold),
                    if (post.trade case final trade?)
                      Text(
                        tradeTerms(trade, post.unitName),
                        style: AppTypography.bodyMedium.copyWith(fontSize: 14),
                      ),
                    if (post.specification case final specification?)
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
