import '../../../../core/widgets/scrollable_modal_content.dart';
import '../../../../core/utils/date_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../community/presentation/widgets/community_widgets.dart';
import '../../data/networking_repository.dart';
import '../../domain/networking_messages.dart';
import '../../domain/trade_details.dart';
import '../../domain/unit_search.dart';

Future<MeasurementUnit?> chooseMeasurementUnit(
  BuildContext context,
  NetworkingRepository repository,
) => showModalBottomSheet<MeasurementUnit>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _UnitSheet(repository),
);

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

  Future<void> _unit() async {
    final repository = context.read<NetworkingRepository>();
    final unit = await chooseMeasurementUnit(context, repository);
    if (unit != null && mounted) {
      setState(() {
        _unitId = unit.id;
        _unitName = unit.name;
        _unitIsStandard = unit.isStandard;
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
      setState(() => _error = 'Đơn vị bên trong phải khác đơn vị của bài.');
      return;
    }
    setState(() {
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
    setState(() {
      if (from) {
        _from = picked;
      } else {
        _until = picked;
      }
    });
  }

  Widget _numberField(String label, TextEditingController controller) => TextFormField(
    controller: controller,
    enabled: widget.enabled,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(labelText: label),
  );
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
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.s2),
            child: Text('Thông tin dưới đây không bắt buộc. Để trống nghĩa là chưa cung cấp.'),
          ),
          TextFormField(
            controller: _price,
            enabled: enabled,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: widget.buying ? 'Ngân sách tối đa (VNĐ)' : 'Giá bán tham khảo (VNĐ)',
              helperText: 'Để trống nếu cần trao đổi giá với đối tác.',
            ),
          ),
          if (priced) ...[
            DropdownButtonFormField<String>(
              isExpanded: true,
              itemHeight: null,
              isDense: MediaQuery.textScalerOf(context).scale(14) <= 18,
              initialValue: _basis,
              decoration: const InputDecoration(labelText: 'Cách tính giá'),
              items: const [
                DropdownMenuItem(value: 'TOTAL', child: Text('Tổng dự kiến')),
                DropdownMenuItem(value: 'PER_UNIT', child: Text('Mỗi đơn vị')),
              ],
              onChanged: enabled ? (v) => setState(() => _basis = v ?? 'TOTAL') : null,
            ),
          ],
          _numberField(widget.buying ? 'Số lượng cần mua' : 'Số lượng có thể cung cấp', _quantity),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Đơn vị tính'),
            subtitle: Text(_unitName ?? 'Chưa chọn'),
            onTap: enabled ? _unit : null,
            trailing: _unitId == null
                ? const Icon(Icons.chevron_right)
                : IconButton(
                    tooltip: 'Bỏ đơn vị tính',
                    onPressed: enabled
                        ? () => setState(() {
                            _unitId = null;
                            _unitName = null;
                            _unitIsStandard = null;
                            _clearPackaging();
                          })
                        : null,
                    icon: const Icon(Icons.clear),
                  ),
          ),
          if (!widget.buying)
            TextFormField(
              controller: _minOrder,
              enabled: enabled,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Đơn tối thiểu (tùy chọn)',
                helperText:
                    'Lượng nhỏ nhất bạn nhận cho một đơn, tính theo ${_unitName ?? 'đơn vị của bài'}.',
                helperMaxLines: 2,
              ),
            ),
          if (_unitId != null && _unitIsStandard != true) ...[
            const SizedBox(height: AppSpacing.s2),
            Text('Quy cách đóng gói (tùy chọn)', style: Theme.of(context).textTheme.titleSmall),
            Text(
              'Khai nếu 1 ${_unitName ?? 'đơn vị'} chứa số lượng cố định, ví dụ “1 thùng = 50 cái”, '
              'để hệ thống so được với bài dùng đơn vị khác.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            TextFormField(
              controller: _packQuantity,
              enabled: enabled,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: '1 ${_unitName ?? 'đơn vị'} chứa bao nhiêu'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Đơn vị bên trong'),
              subtitle: Text(_packUnitName ?? 'Chưa chọn'),
              onTap: enabled ? _packUnit : null,
              trailing: _packUnitId == null
                  ? const Icon(Icons.chevron_right)
                  : IconButton(
                      tooltip: 'Bỏ quy cách đóng gói',
                      onPressed: enabled ? () => setState(_clearPackaging) : null,
                      icon: const Icon(Icons.clear),
                    ),
            ),
          ],
          TextFormField(
            controller: _specification,
            enabled: enabled,
            maxLength: 300,
            decoration: const InputDecoration(
              labelText: 'Quy cách sản phẩm (tùy chọn)',
              hintText: 'Ví dụ: Ly giấy 12oz, 2 lớp, in logo 1 màu',
              helperText: 'Hiển thị cạnh bài của đối tác; hệ thống không tự so sánh.',
            ),
          ),
          TextFormField(
            controller: _location,
            enabled: enabled,
            maxLength: 300,
            decoration: const InputDecoration(
              labelText: 'Địa điểm giao/triển khai',
              helperText: 'Thông tin giao nhận, không dùng để ghép đối tác.',
            ),
          ),
          Text(
            widget.buying
                ? 'Thời gian cần nhận hàng/triển khai'
                : 'Thời gian có thể giao/triển khai',
          ),
          for (final from in [true, false])
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(from ? 'Giao/triển khai từ' : 'Giao/triển khai đến'),
              subtitle: Text(when(from ? _from : _until)),
              onTap: enabled ? () => _date(from) : null,
              trailing: IconButton(
                tooltip: 'Bỏ thời gian giao/triển khai',
                onPressed: enabled
                    ? () => setState(() {
                        if (from) {
                          _from = null;
                        } else {
                          _until = null;
                        }
                      })
                    : null,
                icon: const Icon(Icons.clear),
              ),
            ),
        ],
        if (_error != null) InlineAlert(tone: AlertTone.danger, message: _error!),
      ],
    );
  }
}

class _UnitSheet extends StatefulWidget {
  const _UnitSheet(this.repository);
  final NetworkingRepository repository;
  @override
  State<_UnitSheet> createState() => _UnitSheetState();
}

/// The active catalog fits one read (Backend max 100): loaded once and filtered locally, so typing
/// never reloads the list or makes the sheet jump.
class _UnitSheetState extends State<_UnitSheet> {
  final _search = TextEditingController();
  late Future<List<MeasurementUnit>> _catalog = _load();
  Future<List<MeasurementUnit>> _load() async =>
      (await widget.repository.measurementUnits(1, pageSize: 100)).items;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _choose(MeasurementUnit unit) {
    RecentUnits.remember(unit.id);
    Navigator.pop(context, unit);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<MeasurementUnit>>(
    future: _catalog,
    builder: (context, snapshot) {
      final catalog = snapshot.data ?? const <MeasurementUnit>[];
      final units = rankUnits(catalog, _search.text);
      final byId = {for (final unit in catalog) unit.id: unit};
      // Shortcuts only help when the list is longer than one screen of choices.
      final recent = catalog.length <= 8
          ? const <MeasurementUnit>[]
          : [for (final id in RecentUnits.ids) ?byId[id]];
      return ScrollableModalContent(
        header: [
          Row(
            children: [
              const Expanded(child: Text('Chọn đơn vị tính')),
              IconButton(
                tooltip: 'Đóng',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          TextField(
            controller: _search,
            autofocus: recent.isEmpty,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Tìm đơn vị tính',
              hintText: 'Ví dụ: kg, thùng, m2, khối…',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) {
              if (units.isNotEmpty) _choose(units.first);
            },
          ),
          if (_search.text.trim().isEmpty && recent.isNotEmpty)
            Wrap(
              spacing: AppSpacing.s2,
              runSpacing: AppSpacing.s1,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Dùng gần đây:'),
                for (final unit in recent)
                  ActionChip(label: Text(unit.name), onPressed: () => _choose(unit)),
              ],
            ),
        ],
        body: snapshot.hasError
            ? ListView(
                children: [
                  InlineAlert(
                    tone: AlertTone.warning,
                    message: networkingMessage(
                      snapshot.error is AppFailure
                          ? snapshot.error! as AppFailure
                          : const AppFailure(FailureCategory.unexpected),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _catalog = _load()),
                    child: const Text('Thử lại'),
                  ),
                ],
              )
            : snapshot.connectionState != ConnectionState.done
            ? const Center(child: CircularProgressIndicator())
            : units.isEmpty
            ? const Center(child: Text('Không tìm thấy đơn vị phù hợp. Thử từ khóa khác.'))
            : ListView.builder(
                itemCount: units.length,
                itemBuilder: (context, index) =>
                    ListTile(title: Text(units[index].name), onTap: () => _choose(units[index])),
              ),
      );
    },
  );
}
