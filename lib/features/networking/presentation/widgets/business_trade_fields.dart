import '../../../../core/utils/date_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/inline_alert.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';

import '../../domain/trade_details.dart';
import '../../../../core/utils/vietnam_number.dart';

import 'trade_fields_helpers.dart';

part 'business_trade_selection.dart';
part 'trade_field_panels.dart';
part 'trade_form_fields.dart';

class BusinessTradeFields extends StatefulWidget {
  const BusinessTradeFields({
    super.key,
    required this.initial,
    this.unitName,
    this.packContentUnitName,
    required this.buying,
    required this.enabled,
    this.onChanged,
  });
  final TradeDetails initial;
  final String? unitName, packContentUnitName;
  final bool buying, enabled;
  final VoidCallback? onChanged;
  @override
  State<BusinessTradeFields> createState() => BusinessTradeFieldsState();
}

class BusinessTradeFieldsState extends State<BusinessTradeFields>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  late final _price = TextEditingController(text: _shown(widget.initial.price));
  late final _quantity = TextEditingController(text: _shown(widget.initial.quantity));
  late final _location = TextEditingController(text: widget.initial.location);
  late final _specification = TextEditingController(text: widget.initial.specification);
  late final _minOrder = TextEditingController(text: _shown(widget.initial.minOrderQuantity));
  late final _packQuantity = TextEditingController(
    text: _shown(widget.initial.packContentQuantity),
  );

  /// Whether the price is per unit or for the whole lot. The owner says it with every new price:
  /// a guess here would make the price comparison wrong.
  late String? _basis = widget.initial.price == null ? null : widget.initial.priceBasis;
  late String? _unitId = widget.initial.unitId, _unitName = widget.unitName;
  late String? _packUnitId = widget.initial.packContentUnitId,
      _packUnitName = widget.packContentUnitName;

  /// True when the chosen unit converts by itself (tấn, kg…); null until a unit is picked here.
  bool? _unitIsStandard;

  /// What comparison does with the unit picked here (null for the post's saved unit).
  String? _unitHint;
  late DateTime? _from = widget.initial.requiredFrom, _until = widget.initial.requiredUntil;
  late bool _expanded = widget.initial.hasDetails;
  String? _error;

  /// Why [readInput] refused, for the form to repeat next to its buttons.
  String? get error => _error;
  static String? _shown(num? value) => value == null ? null : formatVietnamNumber(value);
  @override
  void dispose() {
    for (final c in [_price, _quantity, _location, _specification, _minOrder, _packQuantity]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _text(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
  num? _number(TextEditingController c) =>
      _text(c) == null ? null : parseVietnamNumber(c.text, money: c == _price);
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
    if (_text(_price) != null && _basis == null) {
      setState(() {
        _error = 'Chọn cách tính giá: mỗi đơn vị hay tổng cả lô.';
        _expanded = true;
      });
      return null;
    }
    final data = TradeDetails(
      priceBasis: _basis ?? 'TOTAL',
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

  void _clearDate(bool from) => _change(() {
    if (from) {
      _from = null;
    } else {
      _until = null;
    }
  });
  void _update(VoidCallback action) => setState(action);
  void _change(VoidCallback action) {
    setState(action);
    widget.onChanged?.call();
  }

  String? get _unitRowHint =>
      _unitId == null ? 'Chọn đơn vị để so số lượng và giá với bài của đối tác.' : _unitHint;

  void _clearUnit() => _change(() {
    _unitId = null;
    _unitName = null;
    _unitIsStandard = null;
    _unitHint = null;
    _clearPackaging();
  });

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final enabled = widget.enabled;
    final priced = _text(_price) != null;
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
          const _TradeOptionalNote(),
          _TradeTextField(
            controller: _price,
            enabled: enabled,
            number: true,
            money: true,
            label: widget.buying ? 'Ngân sách tối đa (VNĐ)' : 'Giá bán tham khảo (VNĐ)',
            helper: 'Để trống nếu cần trao đổi giá với đối tác.',
            onChanged: (_) => setState(() {}),
          ),
          if (priced)
            _TradePriceBasisField(
              basis: _basis,
              unitName: _unitName,
              onChanged: enabled ? (v) => setState(() => _basis = v) : null,
            ),
          _TradeTextField(
            controller: _quantity,
            enabled: enabled,
            number: true,
            label: widget.buying ? 'Số lượng cần mua' : 'Số lượng có thể cung cấp',
          ),
          _TradeUnitTile(
            title: 'Đơn vị tính',
            clearTooltip: 'Bỏ đơn vị tính',
            unitName: _unitName,
            selected: _unitId != null,
            onPick: enabled ? _unit : null,
            onClear: enabled ? _clearUnit : null,
            hint: _unitRowHint,
          ),
          if (!widget.buying)
            _TradeTextField(
              controller: _minOrder,
              enabled: enabled,
              number: true,
              label: 'Đơn tối thiểu (tùy chọn)',
              helper:
                  'Lượng nhỏ nhất bạn nhận cho một đơn, tính theo ${_unitName ?? 'đơn vị của bài'}.',
              helperMaxLines: 2,
            ),
          if (_unitId != null && _unitIsStandard != true)
            _TradePackaging(
              unitName: _unitName,
              quantity: _packQuantity,
              enabled: enabled,
              packUnitName: _packUnitName,
              packUnitId: _packUnitId,
              onPick: _packUnit,
              onClear: () => _change(_clearPackaging),
            ),
          _TradeNotesFields(specification: _specification, location: _location, enabled: enabled),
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
