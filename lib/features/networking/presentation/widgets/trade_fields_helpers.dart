import 'package:flutter/material.dart';

import '../../domain/networking_repository.dart';

import '../../domain/trade_details.dart';

import 'trade_fields_unit_sheet.dart';

Future<MeasurementUnit?> chooseMeasurementUnit(
  BuildContext context,
  NetworkingRepository repository,
) => showModalBottomSheet<MeasurementUnit>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => TradeFieldsUnitSheet(repository),
);

/// What the platform does with the chosen unit when it compares this post with partners' posts.
String unitConversionHint(MeasurementUnit unit) {
  final factor = unit.factorToBase, base = unit.baseUnitName;
  if (factor != null && base != null) {
    return 'Tự quy đổi khi so với bài khác: 1 ${unit.name} = ${_amount(factor)} $base.';
  }
  if (unit.isStandard) return 'Hệ thống tự quy đổi với các đơn vị cùng loại khi so với bài khác.';
  return 'Khai quy cách đóng gói bên dưới để so được với bài dùng đơn vị khác.';
}

/// 1000 -> "1.000", 0.001 -> "0,001" (Vietnamese separators, no trailing zeros).
String _amount(double value) {
  final parts = value.toStringAsFixed(10).replaceFirst(RegExp(r'\.?0+$'), '').split('.');
  final whole = parts.first.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');
  return parts.length > 1 ? '$whole,${parts[1]}' : whole;
}
