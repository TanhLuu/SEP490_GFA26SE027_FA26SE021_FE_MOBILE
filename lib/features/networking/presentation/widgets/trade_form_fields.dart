part of 'business_trade_fields.dart';

/// One text or number field of the optional trade details.
class _TradeTextField extends StatelessWidget {
  const _TradeTextField({
    required this.controller,
    required this.enabled,
    required this.label,
    this.hint,
    this.helper,
    this.helperMaxLines,
    this.maxLength,
    this.number = false,
    this.money = false,
    this.onChanged,
  });
  final TextEditingController controller;
  final bool enabled;
  final String label;
  final String? hint;
  final String? helper;
  final int? helperMaxLines;
  final int? maxLength;
  final bool number, money;
  final ValueChanged<String>? onChanged;

  /// How a typed number is understood, so "50.000" is never sent as 50 unnoticed.
  String? _understood() {
    final text = controller.text.trim();
    if (!number || text.isEmpty) return null;
    final value = parseVietnamNumber(text, money: money);
    if (value == null) {
      return 'Chưa đúng định dạng số. Ví dụ: ${money ? '50.000' : '1.500 hoặc 12,5'}.';
    }
    final read = formatVietnamNumber(value);
    return money
        ? '= $read đồng'
        : read == text
        ? null
        : '= $read';
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => _field(_understood() ?? helper),
  );

  Widget _field(String? helper) => TextFormField(
    controller: controller,
    enabled: enabled,
    maxLength: maxLength,
    keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : null,
    onChanged: onChanged,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      helperMaxLines: helperMaxLines,
    ),
  );
}

/// Pick-or-clear row for a measurement unit (the post's unit or the packed inner unit).
class _TradeUnitTile extends StatelessWidget {
  const _TradeUnitTile({
    required this.title,
    required this.clearTooltip,
    required this.unitName,
    required this.selected,
    required this.onPick,
    required this.onClear,
    this.hint,
  });
  final String title;
  final String clearTooltip;
  final String? unitName;

  /// Line under the unit: what the comparison does with it.
  final String? hint;
  final bool selected;
  final VoidCallback? onPick;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(title),
    subtitle: hint == null
        ? Text(unitName ?? 'Chưa chọn')
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(unitName ?? 'Chưa chọn'),
              Text(hint!, style: AppTypography.caption),
            ],
          ),
    onTap: onPick,
    trailing: selected
        ? IconButton(tooltip: clearTooltip, onPressed: onClear, icon: const Icon(Icons.clear))
        : const Icon(Icons.chevron_right),
  );
}

/// Whether the price is per unit or for the whole lot; nothing is chosen for the owner.
class _TradePriceBasisField extends StatelessWidget {
  const _TradePriceBasisField({
    required this.basis,
    required this.unitName,
    required this.onChanged,
  });
  final String? basis, unitName;
  final ValueChanged<String?>? onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    isExpanded: true,
    itemHeight: null,
    isDense: MediaQuery.textScalerOf(context).scale(14) <= 18,
    initialValue: basis,
    decoration: const InputDecoration(
      labelText: 'Giá này tính cho',
      hintText: 'Chọn mỗi đơn vị hay tổng cả lô',
    ),
    items: [
      DropdownMenuItem(
        value: 'PER_UNIT',
        child: Text(unitName == null ? 'Mỗi đơn vị' : 'Mỗi $unitName'),
      ),
      const DropdownMenuItem(value: 'TOTAL', child: Text('Tổng cả lô')),
    ],
    onChanged: onChanged,
  );
}

/// Product specification and delivery place (shown beside partners' posts, never matched on).
class _TradeNotesFields extends StatelessWidget {
  const _TradeNotesFields({
    required this.specification,
    required this.location,
    required this.enabled,
  });
  final TextEditingController specification;
  final TextEditingController location;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Column(
    spacing: AppSpacing.s4,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _TradeTextField(
        controller: specification,
        enabled: enabled,
        maxLength: 300,
        label: 'Quy cách sản phẩm (tùy chọn)',
        hint: 'Ví dụ: Ly giấy 12oz, 2 lớp, in logo 1 màu',
        helper: 'Hiển thị cạnh bài của đối tác; hệ thống không tự so sánh.',
      ),
      _TradeTextField(
        controller: location,
        enabled: enabled,
        maxLength: 300,
        label: 'Địa điểm giao/triển khai',
        helper: 'Thông tin giao nhận, không dùng để ghép đối tác.',
      ),
    ],
  );
}

/// The trade details are optional; empty means not provided.
class _TradeOptionalNote extends StatelessWidget {
  const _TradeOptionalNote();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: AppSpacing.s2),
    child: Text('Thông tin dưới đây không bắt buộc. Để trống nghĩa là chưa cung cấp.'),
  );
}
