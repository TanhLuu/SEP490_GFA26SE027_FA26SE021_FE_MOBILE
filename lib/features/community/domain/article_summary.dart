import 'community_models_helpers.dart';

final class ArticleSummary {
  const ArticleSummary({
    required this.articleId,
    required this.title,
    this.summary,
    this.publishedAt,
    this.coverObjectKey,
  });

  factory ArticleSummary.fromJson(Map<String, dynamic> row) => ArticleSummary(
    articleId: communityString(row, 'articleId'),
    title: communityString(row, 'title'),
    summary: communityOptional(row, 'summary'),
    publishedAt: communityDate(row, 'publishedAt'),
    coverObjectKey: communityOptional(row, 'coverObjectKey'),
  );

  final String articleId;
  final String title;
  final String? summary;
  final DateTime? publishedAt;

  /// Stored image chosen as the cover; the feed shows it as the card's thumbnail.
  final String? coverObjectKey;
}
