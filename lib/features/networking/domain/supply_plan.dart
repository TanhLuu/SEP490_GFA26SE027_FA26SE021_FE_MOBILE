import 'networking_models_helpers.dart';
import 'supply_plan_part.dart';

/// Advisory plan over the most relevant suggestions: combine suppliers for a BUY post
/// (BUYER_SOURCING) or spread a SELL offer over buyers (SELLER_DISTRIBUTION). Nothing is ordered,
/// reserved or sent; [notes] are complete Vietnamese sentences.
final class SupplyPlan {
  const SupplyPlan({
    required this.mode,
    required this.status,
    required this.allocatedQuantity,
    required this.coveragePercent,
    required this.sufficientPartnerCount,
    required this.parts,
    required this.notes,
    this.reason,
    this.targetQuantity,
    this.unitName,
    this.estimatedAmount,
    this.budget,
    this.amountStatus,
  });
  static SupplyPlan? fromJson(Object? json) {
    if (json is! Map) return null;
    final row = networkingMap(json);
    return SupplyPlan(
      mode: networkingOptional(row, 'mode') ?? 'BUYER_SOURCING',
      status: networkingOptional(row, 'status') ?? 'NOT_APPLICABLE',
      reason: networkingOptional(row, 'reason'),
      targetQuantity: row['targetQuantity'] as num?,
      unitName: networkingOptional(row, 'unitName'),
      allocatedQuantity: (row['allocatedQuantity'] as num?) ?? 0,
      coveragePercent: (row['coveragePercent'] as num?)?.toInt() ?? 0,
      sufficientPartnerCount: (row['sufficientPartnerCount'] as num?)?.toInt() ?? 0,
      parts: [
        for (final item in row['parts'] is List ? row['parts'] as List : const [])
          if (item is Map) SupplyPlanPart.fromJson(networkingMap(item)),
      ],
      estimatedAmount: row['estimatedAmount'] as num?,
      budget: row['budget'] as num?,
      amountStatus: networkingOptional(row, 'amountStatus'),
      notes: [
        for (final note in row['notes'] is List ? row['notes'] as List : const [])
          if (note is String) note,
      ],
    );
  }

  final String mode, status;
  final String? reason, unitName, amountStatus;
  final num? targetQuantity, estimatedAmount, budget;
  final num allocatedQuantity;
  final int coveragePercent, sufficientPartnerCount;
  final List<SupplyPlanPart> parts;
  final List<String> notes;
  bool get buying => mode == 'BUYER_SOURCING';
}
