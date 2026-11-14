part of 'business_trade_fields.dart';

extension _BusinessTradeSelection on BusinessTradeFieldsState {
  Future<void> _unit() async {
    final repository = context.read<NetworkingRepository>();
    final unit = await chooseMeasurementUnit(context, repository);
    if (unit != null && mounted) {
      _update(() {
        _unitId = unit.id;
        _unitName = unit.name;
        _unitIsStandard = unit.isStandard;
        _unitHint = unitConversionHint(unit);
        if (unit.isStandard || _packUnitId == unit.id) _clearPackaging();
      });
    }
  }

  void _clearPackaging() {
    _packQuantity.clear();
    _packUnitId = null;
    _packUnitName = null;
  }

  Future<void> _packUnit() async {
    final repository = context.read<NetworkingRepository>();
    final unit = await chooseMeasurementUnit(context, repository);
    if (unit == null || !mounted) return;
    if (unit.id == _unitId) {
      _update(() => _error = 'Đơn vị bên trong phải khác đơn vị của bài.');
      return;
    }
    _update(() {
      _packUnitId = unit.id;
      _packUnitName = unit.name;
    });
  }

  Future<void> _date(bool from) async {
    final now = vietnamWallTime(DateTime.now());
    final current = from ? _from : _until;
    final day = await showDatePicker(
      context: context,
      initialDate: current == null ? now : vietnamWallTime(current),
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 10),
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: current == null
          ? TimeOfDay.fromDateTime(now)
          : TimeOfDay.fromDateTime(vietnamWallTime(current)),
    );
    if (time == null || !mounted) return;
    final picked = vietnamInstant(day.year, day.month, day.day, time.hour, time.minute);
    _update(() {
      if (from) {
        _from = picked;
      } else {
        _until = picked;
      }
    });
  }
}
