import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/community_models.dart';

import '../community_routes.dart';
import 'community_widgets.dart';
import 'article_content.dart';
import '../../../../core/widgets/d/d_row_surface.dart';

/// A news row: title, summary and time on the left, the cover as a small square on the right.
class CommunityArticleRow extends StatelessWidget {
  const CommunityArticleRow({
    super.key,
    required this.article,
    required this.tenantId,
    required this.last,
  });
  final ArticleSummary article;
  final String tenantId;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final summary = article.summary;
    return DRowSurface(
      onTap: () => context.push(
        '${communityArticlePath(article.articleId)}?tenantId=${Uri.encodeComponent(tenantId)}',
      ),
      last: last,
      vertical: 16,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  article.title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySemiBold.copyWith(fontSize: 16, height: 22 / 16),
                ),
                if (summary != null && summary.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(fontSize: 13.5, height: 19 / 13.5),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  'Tin tức · ${when(article.publishedAt)}',
                  style: AppTypography.caption.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          if (ArticleCoverImage.canShow(article.coverObjectKey)) ...[
            const SizedBox(width: 14),
            SizedBox(
              width: 76,
              height: 76,
              child: ArticleCoverImage(
                tenantId: tenantId,
                articleId: article.articleId,
                objectKey: article.coverObjectKey!,
                aspectRatio: 1,
                borderRadius: const BorderRadius.all(Radius.circular(12)),
                cacheWidth: 240,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
