import 'networking_models.dart';

final class ProductCatalogGroup {
  const ProductCatalogGroup(this.category, this.posts);
  final ProductCategorySummary? category;
  final List<BusinessNeed> posts;
  String get name => category?.label ?? 'Chưa phân loại';
}

/// The posts shown on a company's profile, wanted and offered, by category.
List<ProductCatalogGroup> groupActiveProducts(Iterable<BusinessNeed> posts) {
  final grouped = <String?, List<BusinessNeed>>{};
  for (final post in posts) {
    if (post.displayStatus == 'ACTIVE') {
      (grouped[post.productCategory?.id] ??= []).add(post);
    }
  }
  final result = [
    for (final rows in grouped.values) ProductCatalogGroup(rows.first.productCategory, rows),
  ];
  result.sort(
    (a, b) => a.category == null
        ? b.category == null
              ? 0
              : 1
        : b.category == null
        ? -1
        : a.name.compareTo(b.name),
  );
  return result;
}
