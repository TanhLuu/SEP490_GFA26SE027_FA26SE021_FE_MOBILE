import 'package_promotion.dart';

class PackageAllowanceValue {
  const PackageAllowanceValue(this.fieldName, this.amount);
  final String fieldName;
  final num? amount;
}

class PackageOffer {
  const PackageOffer({
    this.name = '',
    this.description = '',
    this.packageId,
    this.currentVersionId,
    this.packageVersionId,
    this.billingCycle,
    this.price,
    this.version,
    this.promotion,
    this.allowances = const [],
  });
  final String name, description;
  final String? packageId, currentVersionId, packageVersionId, billingCycle;
  final num? price;
  final int? version;
  final PackagePromotion? promotion;
  final List<PackageAllowanceValue> allowances;
  num? allowanceValue(String key) =>
      allowances.where((field) => field.fieldName == key).firstOrNull?.amount;
}
