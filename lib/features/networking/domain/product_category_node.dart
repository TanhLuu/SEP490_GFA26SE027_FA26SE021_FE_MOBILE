import 'networking_models_helpers.dart';

final class ProductCategoryNode {
  const ProductCategoryNode({
    required this.id,
    required this.code,
    required this.name,
    this.children = const [],
  });
  factory ProductCategoryNode.fromJson(Map<String, dynamic> row) => ProductCategoryNode(
    id: networkingString(row, 'productCategoryId'),
    code: networkingString(row, 'code'),
    name: networkingString(row, 'name'),
    children: [
      for (final child in networkingList(row['children'] ?? const []))
        ProductCategoryNode.fromJson(child),
    ],
  );
  final String id, code, name;
  final List<ProductCategoryNode> children;
}
