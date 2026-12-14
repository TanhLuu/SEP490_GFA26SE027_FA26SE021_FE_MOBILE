import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';

import '../networking_paths.dart';

import '../pages/discovery_pages_helpers.dart';

class RecommendedPostTile extends StatelessWidget {
  const RecommendedPostTile({
    super.key,
    required this.post,
    required this.tenantId,
    required this.reload,
  });
  final VoidCallback reload;
  final String tenantId;

  final RecommendedPost post;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        await context.push(networkingNeedPath(post.businessNeedId, tenantId: tenantId));
        if (context.mounted) reload();
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                (needTypeLabels[post.needType] ?? post.needType).toUpperCase(),
                style: AppTypography.eyebrow.copyWith(
                  fontWeight: FontWeight.w700,
                  color: discoveryKindColor(post.needType),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                post.title,
                style: AppTypography.bodyLarge.copyWith(
                  fontSize: 17,
                  height: 23 / 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (post.description.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  post.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMedium.copyWith(fontSize: 14),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                '${post.companyName} · ${post.productCategory?.label ?? 'Chưa phân loại'}',
                style: AppTypography.caption,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
