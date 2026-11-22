class AllowanceUsage {
  const AllowanceUsage({
    this.fieldName = '',
    this.name = '',
    this.unit = '',
    this.periodEnd,
    this.limit,
    this.used,
    this.remaining,
  });
  final String fieldName, name, unit;
  final String? periodEnd;
  final num? limit, used, remaining;
}
