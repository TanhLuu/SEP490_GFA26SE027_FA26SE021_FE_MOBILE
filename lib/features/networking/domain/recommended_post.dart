import 'product_category_summary.dart';
import 'networking_models_helpers.dart';
import 'trade_details.dart';

class RecommendedPost {
  const RecommendedPost({
    required this.businessNeedId,
    required this.companyName,
    required this.title,
    required this.needType,
    this.productCategory,
    this.matchedPostTitle,
    this.trade,
    this.unitName,
  });
  final String businessNeedId, companyName, title, needType;

  /// The own post this one answers.
  final String? matchedPostTitle;
  final TradeDetails? trade;
  final String? unitName;
  final ProductCategorySummary? productCategory;
  factory RecommendedPost.fromJson(Map<String, dynamic> row) => RecommendedPost(
    productCategory: row['productCategory'] is Map
        ? ProductCategorySummary.fromJson(networkingMap(row['productCategory']))
        : null,
    businessNeedId: networkingString(row, 'businessNeedId'),
    companyName: networkingString(row, 'companyName'),
    title: networkingString(row, 'title'),
    needType: networkingString(row, 'needType'),
    matchedPostTitle: networkingOptional(row, 'matchedPostTitle'),
    trade: row['trade'] is Map ? TradeDetails.fromJson(networkingMap(row['trade'])) : null,
    unitName: networkingOptional(row, 'unitName'),
  );
}
