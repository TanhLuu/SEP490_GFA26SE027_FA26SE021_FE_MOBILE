import 'networking_models_helpers.dart';
import 'trade_details.dart';

final class RelatedPost {
  const RelatedPost(
    this.id,
    this.title, {
    this.specification,
    this.needType,
    this.trade,
    this.unitName,
  });
  factory RelatedPost.fromJson(Map<String, dynamic> row) => RelatedPost(
    networkingString(row, 'businessNeedId'),
    networkingString(row, 'title'),
    specification: networkingOptional(row, 'specification'),
    needType: networkingOptional(row, 'direction'),
    trade: row['trade'] is Map ? TradeDetails.fromJson(networkingMap(row['trade'])) : null,
    unitName: networkingOptional(row, 'unitName'),
  );
  final String id, title;

  /// The partner's own product specification; shown, never compared.
  final String? specification;
  final String? needType, unitName;

  /// Null from a Backend that does not send the terms yet.
  final TradeDetails? trade;
}
