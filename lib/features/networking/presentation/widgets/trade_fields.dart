import '../../../../core/utils/date_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../community/presentation/bloc/community_cubits.dart';
import '../../../community/presentation/widgets/community_widgets.dart';
import '../../data/networking_repository.dart';
import '../../domain/networking_messages.dart';
import '../../domain/trade_details.dart';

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
    required this.buying,
    required this.enabled,
  });
  final TradeDetails initial;
  final String? unitName;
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
  late String _basis = widget.initial.priceBasis;
  late String? _unitId = widget.initial.unitId, _unitName = widget.unitName;
  late DateTime? _from = widget.initial.requiredFrom, _until = widget.initial.requiredUntil;
  late bool _expanded = widget.initial.hasDetails;
  String? _error;
  @override
  void dispose() {
    for (final c in [_price, _quantity, _location]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _text(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
  num? _number(TextEditingController c) =>
      _text(c) == null ? null : num.tryParse(c.text.trim().replaceAll(',', '.'));
  Map<String, Object?>? readInput() {
    if ((_text(_quantity) != null && _number(_quantity) == null) ||
        _text(_price) != null && _number(_price) == null) {
      setState(() {
        _error = 'Nhập số hợp lệ cho giá và số lượng.';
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
    );
    final error = data.validate();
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
      });
    }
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
                          })
                        : null,
                    icon: const Icon(Icons.clear),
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

class _UnitSheetState extends State<_UnitSheet> {
  final _search = TextEditingController();
  String _term = '';
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * .75,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.screen),
      child: Column(
        children: [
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
            decoration: InputDecoration(
              labelText: 'Tìm đơn vị tính',
              suffixIcon: IconButton(
                tooltip: 'Tìm đơn vị',
                onPressed: () => setState(() => _term = _search.text.trim()),
                icon: const Icon(Icons.search),
              ),
            ),
            onSubmitted: (_) => setState(() => _term = _search.text.trim()),
          ),
          Expanded(
            child: BlocProvider(
              key: ValueKey(_term),
              create: (_) => PagedCubit<MeasurementUnit>(
                (page) => widget.repository.measurementUnits(page, search: _term),
              )..refresh(),
              child: PagedListView<MeasurementUnit>(
                copy: networkingCopy,
                describe: networkingMessage,
                emptyTitle: 'Chưa có đơn vị phù hợp',
                emptyMessage: 'Quản trị nền tảng quản lý danh mục đơn vị tính.',
                itemBuilder: (context, unit) =>
                    ListTile(title: Text(unit.name), onTap: () => Navigator.pop(context, unit)),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
