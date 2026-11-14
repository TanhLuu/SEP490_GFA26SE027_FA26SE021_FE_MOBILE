import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/app_ui.dart';

import '../../domain/community_messages.dart';
import '../../domain/community_models.dart';
import '../bloc/community_cubits.dart';

import 'community_widgets.dart';
import 'article_content.dart';

class CommunityNewsDetailContent extends StatelessWidget {
  const CommunityNewsDetailContent({
    super.key,
    required this.article,
    required this.tenantId,
    required this.state,
    required this.association,
  });

  final Article? article;
  final String? tenantId;

  final LoadState<Article> state;

  final CommunityAssociation association;

  @override
  Widget build(BuildContext context) {
    final article = this.article;
    final tenantId = this.tenantId;
    final state = this.state;
    final association = this.association;
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          if (state.loading) const LinearProgressIndicator(),
          if (state.failure != null)
            FailureNotice(
              failure: state.failure!,
              message: communityMessage(state.failure!, readerCopy),
              onRetry: context.read<LoadCubit<Article>>().load,
            ),
          if (article != null)
            FadeSlideIn(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Design D: kind and date, the headline, the lead, then the cover.
                  Text(
                    'Tin tức · ${when(article.publishedAt)}',
                    style: AppTypography.bodyMedium.copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  Semantics(
                    header: true,
                    child: Text(
                      article.title,
                      style: AppTypography.brandTitle.copyWith(
                        fontSize: 30,
                        height: 36 / 30,
                        letterSpacing: -.7,
                      ),
                    ),
                  ),
                  if (article.summary != null && article.summary!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      article.summary!,
                      style: AppTypography.bodyLarge.copyWith(
                        fontSize: 18,
                        height: 27 / 18,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  if (ArticleCoverImage.canShow(article.coverObjectKey)) ...[
                    const SizedBox(height: 20),
                    ArticleCoverImage(
                      tenantId: tenantId ?? association.tenantId,
                      articleId: article.articleId,
                      objectKey: article.coverObjectKey!,
                      borderRadius: const BorderRadius.all(Radius.circular(18)),
                    ),
                  ],
                  const SizedBox(height: 22),
                  ArticleContent(article: article, tenantId: tenantId ?? association.tenantId),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
