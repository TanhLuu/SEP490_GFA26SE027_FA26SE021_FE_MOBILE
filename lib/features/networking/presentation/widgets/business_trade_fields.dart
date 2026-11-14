import '../../../../core/utils/date_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/theme/app_spacing.dart';

import '../../../../core/widgets/inline_alert.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../data/networking_repository.dart';

import '../../domain/trade_details.dart';

import 'trade_fields_helpers.dart';

part 'business_trade_selection.dart';
part 'trade_field_panels.dart';
part 'business_trade_fields_section5.dart';
part 'business_trade_fields_section4.dart';
part 'business_trade_fields_section3.dart';
part 'business_trade_fields_section2.dart';
part 'business_trade_fields_section.dart';
part 'business_trade_fields_details.dart';
part 'business_trade_fields_content.dart';

class BusinessTradeFields extends StatefulWidget {
  const BusinessTradeFields({
    super.key,
    required this.initial,
    this.unitName,
    this.packContentUnitName,
    required this.buying,
    required this.enabled,
  });
  final TradeDetails initial;
  final String? unitName, packContentUnitName;
  final bool buying, enabled;
  @override
  State<BusinessTradeFields> createState() => BusinessTradeFieldsState();
}

class BusinessTradeFieldsState extends State<BusinessTradeFields>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  late final _price = TextEditingController(text: widget.initial.price?.toString());
  late final _quantity = TextEditingController(text: widget.initial.quantity?.toString());
  late final _location = TextEditingController(text: widget.initial.location);
  late final _specification = TextEditingController(text: widget.initial.specification);
  late final _minOrder = TextEditingController(text: widget.initial.minOrderQuantity?.toString());
  late final _packQuantity = TextEditingController(
    text: widget.initial.packContentQuantity?.toString(),
  );
  late String _basis = widget.initial.priceBasis;
  late String? _unitId = widget.initial.unitId, _unitName = widget.unitName;
  late String? _packUnitId = widget.initial.packContentUnitId,
      _packUnitName = widget.packContentUnitName;

  /// True when the chosen unit converts by itself (tấn, kg…); null until a unit is picked here.
  bool? _unitIsStandard;
  late DateTime? _from = widget.initial.requiredFrom, _until = widget.initial.requiredUntil;
  late bool _expanded = widget.initial.hasDetails;
  String? _error;
  @override
  void dispose() {
    for (final c in [_price, _quantity, _location, _specification, _minOrder, _packQuantity]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _text(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
  num? _number(TextEditingController c) =>
      _text(c) == null ? null : num.tryParse(c.text.trim().replaceAll(',', '.'));
  Map<String, Object?>? readInput() {
    final packable = _unitId != null && _unitIsStandard != true;
    if ([
      _quantity,
      _price,
      if (!widget.buying) _minOrder,
      if (packable) _packQuantity,
    ].any((c) => _text(c) != null && _number(c) == null)) {
      setState(() {
        _error = 'Nhập số hợp lệ cho giá, số lượng, đơn tối thiểu và quy cách đóng gói.';
        _expanded = true;
      });
      return null;
    }
    final data = TradeDetails(
      priceBasis: _basis,
      price: _number(_price),
      quantity: _number(_quantity),
      unitId: _unitId,
      location: _text(_location),
      requiredFrom: _from,
      requiredUntil: _until,
      specification: _text(_specification),
      minOrderQuantity: widget.buying ? null : _number(_minOrder),
      packContentQuantity: packable ? _number(_packQuantity) : null,
      packContentUnitId: packable ? _packUnitId : null,
    );
    final error = data.validate(buying: widget.buying);
    setState(() {
      _error = error;
      if (error != null) _expanded = true;
    });
    return error == null ? data.toInput() : null;
  }

  Widget _numberField(String label, TextEditingController controller) => TextFormField(
    controller: controller,
    enabled: widget.enabled,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(labelText: label),
  );
  void _clearDate(bool from) => setState(() {
    if (from) {
      _from = null;
    } else {
      _until = null;
    }
  });
  void _update(VoidCallback action) => setState(action);

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final enabled = widget.enabled;
    final priced = _text(_price) != null;
    final void Function()? clearUnit = enabled
        ? () => setState(() {
            _unitId = null;
            _unitName = null;
            _unitIsStandard = null;
            _clearPackaging();
          })
        : null;
    final void Function(String?)? changePriceBasis = enabled
        ? (v) => setState(() => _basis = v ?? 'TOTAL')
        : null;
    return Column(
      spacing: AppSpacing.s4,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton(
          onPressed: () => setState(() => _expanded = !_expanded),
          child: Text(
            _expanded ? 'Thu gọn thông tin giao dịch' : 'Thêm thông tin giao dịch (tùy chọn)',
          ),
        ),
        if (_expanded) ...[
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.s2),
            child: Text('Thông tin dưới đây không bắt buộc. Để trống nghĩa là chưa cung cấp.'),
          ),
          _BusinessTradeFieldsSection3(
            price: _price,
            enabled: enabled,
            widget: widget,
            onChangedCallback0: (_) => setState(() {}),
          ),
          if (priced) ...[
            _BusinessTradeFieldsSection5(basis: _basis, onChangedCallback0: changePriceBasis),
          ],
          _numberField(widget.buying ? 'Số lượng cần mua' : 'Số lượng có thể cung cấp', _quantity),
          _BusinessTradeFieldsSection4(
            unitName: _unitName,
            unitId: _unitId,
            onTapCallback0: enabled ? _unit : null,
            onPressedCallback1: clearUnit,
          ),
          if (!widget.buying)
            _BusinessTradeFieldsContent(minOrder: _minOrder, enabled: enabled, unitName: _unitName),
          if (_unitId != null && _unitIsStandard != true) ...[
            _TradePackaging(
              unitName: _unitName,
              quantity: _packQuantity,
              enabled: enabled,
              packUnitName: _packUnitName,
              packUnitId: _packUnitId,
              onPick: _packUnit,
              onClear: () => setState(_clearPackaging),
            ),
          ],
          _BusinessTradeFieldsDetails(specification: _specification, enabled: enabled),
          _BusinessTradeFieldsSection(location: _location, enabled: enabled),
          _TradeDeliveryDates(
            buying: widget.buying,
            enabled: enabled,
            start: _from,
            end: _until,
            onPick: _date,
            onClear: _clearDate,
          ),
        ],
        if (_error != null) InlineAlert(tone: AlertTone.danger, message: _error!),
      ],
    );
  }
}
