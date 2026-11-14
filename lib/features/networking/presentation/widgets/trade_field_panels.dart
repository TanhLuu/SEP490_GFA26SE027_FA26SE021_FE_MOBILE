part of 'business_trade_fields.dart';

class _TradePackaging extends StatelessWidget {
  const _TradePackaging({
    required this.unitName,
    required this.quantity,
    required this.enabled,
    required this.packUnitName,
    required this.packUnitId,
    required this.onPick,
    required this.onClear,
  });
  final String? unitName, packUnitName, packUnitId;
  final TextEditingController quantity;
  final bool enabled;
  final VoidCallback onPick, onClear;
  @override
  Widget build(BuildContext context) => Column(
    spacing: AppSpacing.s4,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: AppSpacing.s2),
      Text('Quy cách đóng gói (tùy chọn)', style: Theme.of(context).textTheme.titleSmall),
      Text(
        'Khai nếu 1 ${unitName ?? 'đơn vị'} chứa số lượng cố định, ví dụ “1 thùng = 50 cái”, '
        'để hệ thống so được với bài dùng đơn vị khác.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      TextFormField(
        controller: quantity,
        enabled: enabled,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: '1 ${unitName ?? 'đơn vị'} chứa bao nhiêu'),
      ),
      _TradeUnitTile(
        title: 'Đơn vị bên trong',
        clearTooltip: 'Bỏ quy cách đóng gói',
        unitName: packUnitName,
        selected: packUnitId != null,
        onPick: enabled ? onPick : null,
        onClear: enabled ? onClear : null,
      ),
    ],
  );
}

class _TradeDeliveryDates extends StatelessWidget {
  const _TradeDeliveryDates({
    required this.buying,
    required this.enabled,
    required this.start,
    required this.end,
    required this.onPick,
    required this.onClear,
  });
  final bool buying, enabled;
  final DateTime? start, end;
  final ValueChanged<bool> onPick, onClear;
  @override
  Widget build(BuildContext context) => Column(
    spacing: AppSpacing.s4,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(buying ? 'Thời gian cần nhận hàng/triển khai' : 'Thời gian có thể giao/triển khai'),
      for (final from in [true, false])
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(from ? 'Giao/triển khai từ' : 'Giao/triển khai đến'),
          subtitle: Text(when(from ? start : end)),
          onTap: enabled ? () => onPick(from) : null,
          trailing: IconButton(
            tooltip: 'Bỏ thời gian giao/triển khai',
            onPressed: enabled ? () => onClear(from) : null,
            icon: const Icon(Icons.clear),
          ),
        ),
    ],
  );
}
