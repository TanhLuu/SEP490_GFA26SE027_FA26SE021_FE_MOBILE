/// One trade term (PRICE, QUANTITY, MIN_ORDER, TIME, LOCATION, SPEC) compared with the partner's related post,
/// judged for the post owner: MET, NOT_MET or UNKNOWN (missing or incomparable data), with a
/// Vietnamese explanation.
final class TradeCondition {
  const TradeCondition(this.code, this.status, this.detail);
  factory TradeCondition.fromJson(Map<String, dynamic> row) => TradeCondition(
    '${row['code'] ?? ''}',
    '${row['status'] ?? ''}',
    row['detail'] is String ? row['detail'] as String : '',
  );
  final String code, status, detail;
}
