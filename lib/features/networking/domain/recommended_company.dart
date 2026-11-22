import '../../../core/error/app_failure.dart';
import 'company_profile.dart';
import 'networking_models_helpers.dart';
import 'related_post.dart';
import 'trade_condition.dart';

/// A member company the Backend ranked for one of the Company's own needs. Ranking is keyword
/// relevance computed by the AI Service (no generative model); results are advisory.
final class RecommendedCompany {
  const RecommendedCompany({
    required this.company,
    required this.rank,
    required this.score,
    this.isNew = false,
    this.scoreKind = 'LEXICAL_FTS',
    this.firstRecommendedAt,
    this.relatedPost,
    this.conditions = const [],
  });

  factory RecommendedCompany.fromJson(Map<String, dynamic> row) {
    final score = row['lexicalScore'];
    if (score is! num || !score.isFinite || score < 0) {
      throw const AppFailure(FailureCategory.unexpected);
    }
    return RecommendedCompany(
      company: CompanyProfile.fromJson(row),
      rank: networkingInt(row, 'rank'),
      score: score.toDouble(),
      scoreKind: switch (row['scoreKind']) {
        'EMBEDDING_COSINE' => 'EMBEDDING_COSINE',
        'BASIC_KEYWORD' => 'BASIC_KEYWORD',
        _ => 'LEXICAL_FTS',
      },
      isNew: row['isNew'] == true,
      firstRecommendedAt: networkingDate(row, 'firstRecommendedAt'),
      relatedPost: row['relatedPost'] is Map
          ? RelatedPost.fromJson(networkingMap(row['relatedPost']))
          : null,
      conditions: [
        for (final item in row['conditions'] is List ? row['conditions'] as List : const [])
          if (item is Map) TradeCondition.fromJson(networkingMap(item)),
      ],
    );
  }

  final CompanyProfile company;
  final int rank;
  final double score;
  final RelatedPost? relatedPost;
  final String scoreKind;

  /// Ranked by B2B keywords while the AI Service was unavailable; never shown as an AI suggestion.
  bool get isBasic => scoreKind == 'BASIC_KEYWORD';

  /// Trade terms compared with [relatedPost]; kept apart from [score].
  final List<TradeCondition> conditions;

  /// Suggested for the need and not yet seen by the owner (stored need lists only).
  final bool isNew;
  final DateTime? firstRecommendedAt;
}
