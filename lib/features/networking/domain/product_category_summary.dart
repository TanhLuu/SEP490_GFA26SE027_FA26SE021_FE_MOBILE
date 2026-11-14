import 'networking_models_helpers.dart';

final class ProductCategorySummary {
  const ProductCategorySummary({
    required this.id,
    required this.code,
    required this.name,
    this.parentName,
  });
  factory ProductCategorySummary.fromJson(Map<String, dynamic> row) => ProductCategorySummary(
    id: networkingString(row, 'id'),
    code: networkingString(row, 'code'),
    name: networkingString(row, 'name'),
    parentName: networkingOptional(row, 'parentName'),
  );
  final String id, code, name;
  final String? parentName;
  String get label => parentName == null ? name : '$parentName › $name';
}
