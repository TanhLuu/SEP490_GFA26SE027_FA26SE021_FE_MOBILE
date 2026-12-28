class TradeDetails {
  const TradeDetails({
    this.priceBasis = 'TOTAL',
    this.price,
    this.quantity,
    this.unitId,
    this.location,
    this.requiredFrom,
    this.requiredUntil,
    this.specification,
    this.minOrderQuantity,
    this.packContentQuantity,
    this.packContentUnitId,
  });
  factory TradeDetails.fromJson(Map<String, dynamic> row) => TradeDetails(
    priceBasis: row['priceBasis'] as String? ?? 'TOTAL',
    price: row['price'] as num?,
    quantity: row['quantity'] as num?,
    unitId: row['unitId'] as String?,
    location: row['location'] as String?,
    requiredFrom: DateTime.tryParse(row['requiredFrom'] as String? ?? ''),
    requiredUntil: DateTime.tryParse(row['requiredUntil'] as String? ?? ''),
    specification: row['specification'] as String?,
    minOrderQuantity: row['minOrderQuantity'] as num?,
    packContentQuantity: row['packContentQuantity'] as num?,
    packContentUnitId: row['packContentUnitId'] as String?,
  );
  final String? unitId, location, specification, packContentUnitId;
  final String priceBasis;
  final num? price, quantity, minOrderQuantity, packContentQuantity;
  final DateTime? requiredFrom, requiredUntil;

  /// The terms for a repost: a delivery window that has already ended is dropped, so the owner
  /// chooses a new one (an ended window cannot be published).
  TradeDetails forRepost(DateTime now) => requiredUntil == null || requiredUntil!.isAfter(now)
      ? this
      : TradeDetails(
          priceBasis: priceBasis,
          price: price,
          quantity: quantity,
          unitId: unitId,
          location: location,
          specification: specification,
          minOrderQuantity: minOrderQuantity,
          packContentQuantity: packContentQuantity,
          packContentUnitId: packContentUnitId,
        );
  bool get hasDetails =>
      price != null ||
      quantity != null ||
      unitId != null ||
      (location?.isNotEmpty ?? false) ||
      (specification?.isNotEmpty ?? false) ||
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
    'specification': specification,
    'minOrderQuantity': minOrderQuantity,
    'packContentQuantity': packContentQuantity,
    'packContentUnitId': packContentUnitId,
  };

  static bool _invalid(num? value, int precision, num max) =>
      value != null &&
      (!value.isFinite ||
          value <= 0 ||
          value > max ||
          num.parse(value.toStringAsFixed(precision)) != value);

  /// Client checks mirror the Backend rules (the Backend still decides). A minimum order is only
  /// sent for SELL posts.
  String? validate({bool buying = false}) {
    if ((location?.trim().length ?? 0) > 300) return 'Địa điểm tối đa 300 ký tự.';
    if ((specification?.trim().length ?? 0) > 300) return 'Quy cách sản phẩm tối đa 300 ký tự.';
    if (!['TOTAL', 'PER_UNIT'].contains(priceBasis)) return 'Cách tính giá không hợp lệ.';
    if (_invalid(price, 2, 999999999999999)) return 'Giá phải dương, tối đa 2 số thập phân.';
    if (_invalid(quantity, 3, 999999999999)) return 'Số lượng phải dương, tối đa 3 số thập phân.';
    if ((quantity != null || price != null && priceBasis == 'PER_UNIT') &&
        (unitId == null || unitId!.isEmpty)) {
      return 'Vui lòng chọn đơn vị tính từ danh mục.';
    }
    if (!buying && minOrderQuantity != null) {
      if (_invalid(minOrderQuantity, 3, 999999999999)) {
        return 'Đơn tối thiểu phải dương, tối đa 3 số thập phân.';
      }
      if (quantity == null || minOrderQuantity! > quantity!) {
        return 'Đơn tối thiểu không được lớn hơn số lượng có thể cung cấp.';
      }
    }
    if (packContentQuantity != null || packContentUnitId != null) {
      if (_invalid(packContentQuantity, 3, 999999999999) || packContentQuantity == null) {
        return 'Nhập số lượng trong một đơn vị đóng gói (số dương, tối đa 3 số thập phân).';
      }
      if (unitId == null || packContentUnitId == null || packContentUnitId == unitId) {
        return 'Quy cách đóng gói cần đơn vị bên trong khác đơn vị của bài.';
      }
    }
    if (requiredFrom != null && requiredUntil != null && requiredUntil!.isBefore(requiredFrom!)) {
      return 'Thời gian kết thúc giao/triển khai phải từ ngày bắt đầu trở đi.';
    }
    return null;
  }
}

class MeasurementUnit {
  const MeasurementUnit(
    this.id,
    this.name, {
    this.isStandard = false,
    this.code = '',
    this.baseUnitName,
    this.factorToBase,
  });
  factory MeasurementUnit.fromJson(Map<String, dynamic> row) => MeasurementUnit(
    row['measurementUnitId'] as String,
    row['name'] as String,
    isStandard: row['isStandard'] == true,
    code: row['code'] as String? ?? '',
    baseUnitName: row['baseUnitName'] as String?,
    factorToBase: (row['factorToBase'] as num?)?.toDouble(),
  );
  final String id, name;

  /// Standard conversion set by the platform: one unit = [factorToBase] [baseUnitName] (1 tấn = 1000 kg).
  final String? baseUnitName;
  final double? factorToBase;

  /// Stable catalog code, e.g. DVT-STD-KG for seeded units.
  final String code;

  /// Converts by itself (tấn, kg…); packaging is only declared for other units (thùng, bao…).
  final bool isStandard;
}
