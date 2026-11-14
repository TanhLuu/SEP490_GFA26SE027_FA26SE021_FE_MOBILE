import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/community_models.dart';

import 'article_content.dart';
import 'community_widgets.dart';

/// One article in the feed (design D): title, summary and time on the left, the cover as a small
/// square on the right, rows parted by a hairline.
class NewsBrowserArticleCard extends StatelessWidget {
  const NewsBrowserArticleCard({
    super.key,
    required this.article,
    required this.tenantId,
    required this.onTap,
  });
  final ArticleSummary article;
  final String tenantId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final summary = article.summary;
    return InkWell(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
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
                      style: AppTypography.titleSmall.copyWith(
                        fontSize: 18,
                        height: 24 / 18,
                        letterSpacing: -.2,
                      ),
                    ),
                    if (summary != null && summary.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        summary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodyMedium.copyWith(fontSize: 14, height: 20 / 14),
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
        ),
      ),
    );
  }
}
