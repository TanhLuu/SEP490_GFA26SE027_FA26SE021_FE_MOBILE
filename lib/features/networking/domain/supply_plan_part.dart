import 'networking_models_helpers.dart';

/// One partner's share of a supply plan; quantities and [unitPrice] are in the owner's unit.
final class SupplyPlanPart {
  const SupplyPlanPart({
    required this.companyId,
    required this.displayName,
    required this.postTitle,
    required this.partnerQuantityText,
    required this.allocatedQuantity,
    required this.sharePercent,
    required this.timeStatus,
    this.specification,
    this.location,
    this.minOrderQuantity,
    this.unitPrice,
    this.partAmount,
  });
  factory SupplyPlanPart.fromJson(Map<String, dynamic> row) => SupplyPlanPart(
    companyId: networkingString(row, 'companyId'),
    displayName: networkingString(row, 'displayName'),
    postTitle: networkingOptional(row, 'postTitle') ?? '',
    partnerQuantityText: networkingOptional(row, 'partnerQuantityText') ?? '',
    allocatedQuantity: (row['allocatedQuantity'] as num?) ?? 0,
    sharePercent: (row['sharePercent'] as num?)?.toInt() ?? 0,
    timeStatus: networkingOptional(row, 'timeStatus') ?? 'UNKNOWN',
    specification: networkingOptional(row, 'specification'),
    location: networkingOptional(row, 'location'),
    minOrderQuantity: row['minOrderQuantity'] as num?,
    unitPrice: row['unitPrice'] as num?,
    partAmount: row['partAmount'] as num?,
  );
  final String companyId, displayName, postTitle, partnerQuantityText, timeStatus;
  final String? specification, location;
  final num allocatedQuantity;
  final int sharePercent;
  final num? minOrderQuantity, unitPrice, partAmount;
}
