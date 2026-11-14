part of 'business_trade_fields.dart';

class _BusinessTradeFieldsSection4 extends StatelessWidget {
  const _BusinessTradeFieldsSection4({
    required this.unitName,
    required this.unitId,
    required this.onTapCallback0,
    required this.onPressedCallback1,
  });

  final String? unitName;
  final String? unitId;

  final void Function()? onTapCallback0;

  final void Function()? onPressedCallback1;

  @override
  Widget build(BuildContext context) {
    final unitName = this.unitName;
    final unitId = this.unitId;
    final onTapCallback0 = this.onTapCallback0;
    final onPressedCallback1 = this.onPressedCallback1;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text('Đơn vị tính'),
      subtitle: Text(unitName ?? 'Chưa chọn'),
      onTap: onTapCallback0,
      trailing: unitId == null
          ? const Icon(Icons.chevron_right)
          : IconButton(
              tooltip: 'Bỏ đơn vị tính',
              onPressed: onPressedCallback1,
              icon: const Icon(Icons.clear),
            ),
    );
  }
}
