import 'networking_models_helpers.dart';
import 'supply_plan.dart';
import 'recommended_company.dart';

/// Stored suggestions the Backend keeps current in the background (no AI call when read).
/// `pending` before the first list; `refreshing` while a newer one is computed; `lastErrorCode`
/// explains a failed refresh while the previous list is still shown.
final class StoredRecommendations {
  const StoredRecommendations({
    required this.pending,
    required this.refreshing,
    required this.items,
    this.generatedAt,
    this.lastErrorCode,
    this.supplyPlan,
    this.rankingMethod = 'DETERMINISTIC_LEXICAL',
  });

  factory StoredRecommendations.fromJson(Object? json) {
    final row = networkingMap(json);
    return StoredRecommendations(
      pending: networkingString(row, 'status') == 'PENDING',
      refreshing: row['refreshing'] == true,
      generatedAt: networkingDate(row, 'generatedAt'),
      lastErrorCode: networkingOptional(row, 'lastErrorCode'),
      items: recommendationsFromJson(row),
      supplyPlan: SupplyPlan.fromJson(row['supplyPlan']),
      rankingMethod: row['rankingMethod'] is String
          ? row['rankingMethod'] as String
          : 'DETERMINISTIC_LEXICAL',
    );
  }

  final bool pending;
  final bool refreshing;
  final DateTime? generatedAt;
  final String? lastErrorCode;
  final List<RecommendedCompany> items;

  /// Null while pending; recomputed by the Backend on the next read.
  final SupplyPlan? supplyPlan;
  final String rankingMethod;

  bool get isBasicFallback => rankingMethod == 'BASIC_KEYWORD';

  bool get waiting => pending || refreshing;
  StoredRecommendations without(String companyId) => StoredRecommendations(
    pending: pending,
    refreshing: true,
    generatedAt: generatedAt,
    lastErrorCode: lastErrorCode,
    rankingMethod: rankingMethod,
    items: [
      for (final item in items)
        if (!networkingSame(item.company.companyId, companyId)) item,
    ],
  );
}
