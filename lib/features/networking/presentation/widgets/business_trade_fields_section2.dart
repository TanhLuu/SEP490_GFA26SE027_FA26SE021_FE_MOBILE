part of 'business_trade_fields.dart';

class _BusinessTradeFieldsSection2 extends StatelessWidget {
  const _BusinessTradeFieldsSection2({
    required this.packUnitName,
    required this.packUnitId,
    required this.onTapCallback0,
    required this.onPressedCallback1,
  });

  final String? packUnitName;
  final String? packUnitId;

  final void Function()? onTapCallback0;

  final void Function()? onPressedCallback1;

  @override
  Widget build(BuildContext context) {
    final packUnitName = this.packUnitName;
    final packUnitId = this.packUnitId;
    final onTapCallback0 = this.onTapCallback0;
    final onPressedCallback1 = this.onPressedCallback1;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text('Đơn vị bên trong'),
      subtitle: Text(packUnitName ?? 'Chưa chọn'),
      onTap: onTapCallback0,
      trailing: packUnitId == null
          ? const Icon(Icons.chevron_right)
          : IconButton(
              tooltip: 'Bỏ quy cách đóng gói',
              onPressed: onPressedCallback1,
              icon: const Icon(Icons.clear),
            ),
    );
  }
}
