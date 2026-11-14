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
