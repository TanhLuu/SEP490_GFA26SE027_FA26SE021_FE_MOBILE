import 'community_models_helpers.dart';
import 'article_media.dart';

final class Article {
  const Article({
    required this.articleId,
    required this.title,
    required this.body,
    this.bodyFormat = "TEXT",
    this.coverObjectKey,
    this.summary,
    this.publishedAt,
    this.media = const [],
  });

  factory Article.fromJson(Object? value) {
    final row = communityMap(value);
    return Article(
      articleId: communityString(row, 'articleId'),
      title: communityString(row, 'title'),
      body: communityString(row, 'body'),
      bodyFormat: communityOptional(row, 'bodyFormat') ?? 'TEXT',
      coverObjectKey: communityOptional(row, 'coverObjectKey'),
      summary: communityOptional(row, 'summary'),
      publishedAt: communityDate(row, 'publishedAt'),
      media: communityList(row['media'] ?? const []).map(ArticleMedia.fromJson).toList(),
    );
  }

  final String articleId;
  final String title;
  final String body;
  final String bodyFormat;
  final String? coverObjectKey;
  final String? summary;
  final DateTime? publishedAt;
  final List<ArticleMedia> media;
}
