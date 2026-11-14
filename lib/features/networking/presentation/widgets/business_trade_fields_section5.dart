part of 'business_trade_fields.dart';

class _BusinessTradeFieldsSection5 extends StatelessWidget {
  const _BusinessTradeFieldsSection5({required this.basis, required this.onChangedCallback0});

  final String basis;

  final void Function(String?)? onChangedCallback0;

  @override
  Widget build(BuildContext context) {
    final basis = this.basis;
    final onChangedCallback0 = this.onChangedCallback0;
    return DropdownButtonFormField<String>(
      isExpanded: true,
      itemHeight: null,
      isDense: MediaQuery.textScalerOf(context).scale(14) <= 18,
      initialValue: basis,
      decoration: const InputDecoration(labelText: 'Cách tính giá'),
      items: const [
        DropdownMenuItem(value: 'TOTAL', child: Text('Tổng dự kiến')),
        DropdownMenuItem(value: 'PER_UNIT', child: Text('Mỗi đơn vị')),
      ],
      onChanged: onChangedCallback0,
    );
  }
}
