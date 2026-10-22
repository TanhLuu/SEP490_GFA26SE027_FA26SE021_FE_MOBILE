import '../../../core/error/app_failure.dart';

final class CompanyCatalogItem {
  const CompanyCatalogItem({
    required this.id,
    required this.kind,
    required this.name,
    this.description,
    this.price,
    this.unitId,
    this.unitName,
    required this.status,
    required this.version,
  });
  final String id, kind, name, status;
  final String? description, unitId, unitName;
  final num? price;
  final int version;
  factory CompanyCatalogItem.fromJson(Map<String, dynamic> row) {
    if (row['catalogItemId'] is! String ||
        (row['catalogItemId'] as String).isEmpty ||
        row['name'] is! String ||
        !['PRODUCT', 'SERVICE'].contains(row['kind']) ||
        !['ACTIVE', 'HIDDEN'].contains(row['status']) ||
        row['version'] is! int ||
        row['version'] < 1 ||
        row['price'] != null &&
            (row['price'] is! num || !(row['price'] as num).isFinite || row['price'] < 0)) {
      throw const AppFailure(FailureCategory.unexpected);
    }
    return CompanyCatalogItem(
      id: row['catalogItemId'],
      kind: row['kind'],
      name: row['name'],
      description: row['description'] as String?,
      price: row['price'] as num?,
      unitId: row['unitId'] as String?,
      unitName: row['unitName'] as String?,
      status: row['status'],
      version: row['version'],
    );
  }
  Map<String, Object?> input({String? status}) => {
    'kind': kind,
    'name': name,
    'description': description,
    'price': price,
    'unitId': unitId,
    'status': status ?? this.status,
    'expectedVersion': version,
  };
}
