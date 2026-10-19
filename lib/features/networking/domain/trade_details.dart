class TradeDetails {
  const TradeDetails({
    this.priceBasis = 'TOTAL',
    this.price,
    this.quantity,
    this.unitId,
    this.location,
    this.requiredFrom,
    this.requiredUntil,
  });
  factory TradeDetails.fromJson(Map<String, dynamic> row) => TradeDetails(
    priceBasis: row['priceBasis'] as String? ?? 'TOTAL',
    price: row['price'] as num?,
    quantity: row['quantity'] as num?,
    unitId: row['unitId'] as String?,
    location: row['location'] as String?,
    requiredFrom: DateTime.tryParse(row['requiredFrom'] as String? ?? ''),
    requiredUntil: DateTime.tryParse(row['requiredUntil'] as String? ?? ''),
  );
  final String? unitId, location;
  final String priceBasis;
  final num? price, quantity;
  final DateTime? requiredFrom, requiredUntil;
  bool get hasDetails =>
      price != null ||
      quantity != null ||
      unitId != null ||
      (location?.isNotEmpty ?? false) ||
      requiredFrom != null ||
      requiredUntil != null;
  Map<String, Object?> toInput() => {
    'priceBasis': price == null ? 'TOTAL' : priceBasis,
    'price': price,
    'quantity': quantity,
    'unitId': unitId,
    'location': location,
    'requiredFrom': requiredFrom?.toUtc().toIso8601String(),
    'requiredUntil': requiredUntil?.toUtc().toIso8601String(),
  };
  String? validate() {
    if ((location?.trim().length ?? 0) > 300) return 'Địa điểm tối đa 300 ký tự.';
    if (!['TOTAL', 'PER_UNIT'].contains(priceBasis)) return 'Cách tính giá không hợp lệ.';
    for (final value in [price]) {
      if (value != null &&
          (!value.isFinite ||
              value <= 0 ||
              value > 999999999999999 ||
              num.parse(value.toStringAsFixed(2)) != value)) {
        return 'Giá phải dương, tối đa 2 số thập phân.';
      }
    }
    if (quantity != null &&
        (!quantity!.isFinite ||
            quantity! <= 0 ||
            quantity! > 999999999999 ||
            num.parse(quantity!.toStringAsFixed(3)) != quantity)) {
      return 'Số lượng phải dương, tối đa 3 số thập phân.';
    }
    if ((quantity != null || price != null && priceBasis == 'PER_UNIT') &&
        (unitId == null || unitId!.isEmpty)) {
      return 'Chọn đơn vị tính từ danh mục.';
    }
    if (requiredFrom != null && requiredUntil != null && requiredUntil!.isBefore(requiredFrom!)) {
      return 'Thời gian kết thúc giao/triển khai phải từ ngày bắt đầu trở đi.';
    }
    return null;
  }
}

class MeasurementUnit {
  const MeasurementUnit(this.id, this.name);
  factory MeasurementUnit.fromJson(Map<String, dynamic> row) =>
      MeasurementUnit(row['measurementUnitId'] as String, row['name'] as String);
  final String id, name;
}
