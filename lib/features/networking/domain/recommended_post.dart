import 'product_category_summary.dart';
import 'networking_models_helpers.dart';

class RecommendedPost {
  const RecommendedPost({
    required this.businessNeedId,
    required this.companyName,
    required this.title,
    required this.description,
    required this.needType,
    this.productCategory,
  });
  final String businessNeedId, companyName, title, description, needType;
  final ProductCategorySummary? productCategory;
  factory RecommendedPost.fromJson(Map<String, dynamic> row) => RecommendedPost(
    productCategory: row['productCategory'] is Map
        ? ProductCategorySummary.fromJson(networkingMap(row['productCategory']))
        : null,
    businessNeedId: networkingString(row, 'businessNeedId'),
    companyName: networkingString(row, 'companyName'),
    title: networkingString(row, 'title'),
    description: networkingString(row, 'description'),
    needType: networkingString(row, 'needType'),
  );
}
