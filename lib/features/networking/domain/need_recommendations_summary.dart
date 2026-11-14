import 'networking_models_helpers.dart';
import 'stored_recommendations.dart';

/// One of the Company's active needs with its top suggestions (the "AI suggestions" overview).
final class NeedRecommendationsSummary {
  const NeedRecommendationsSummary({
    required this.businessNeedId,
    required this.title,
    required this.needType,
    required this.newCount,
    required this.recommendations,
  });

  factory NeedRecommendationsSummary.fromJson(Map<String, dynamic> row) =>
      NeedRecommendationsSummary(
        businessNeedId: networkingString(row, 'businessNeedId'),
        title: networkingString(row, 'title'),
        needType: networkingString(row, 'needType'),
        newCount: networkingInt(row, 'newCount'),
        recommendations: StoredRecommendations.fromJson(row['recommendations']),
      );

  final String businessNeedId;
  final String title;
  final String needType;
  final int newCount;
  final StoredRecommendations recommendations;
}
