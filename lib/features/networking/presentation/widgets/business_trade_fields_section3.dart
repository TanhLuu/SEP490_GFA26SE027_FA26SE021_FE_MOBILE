part of 'business_trade_fields.dart';

class _BusinessTradeFieldsSection3 extends StatelessWidget {
  const _BusinessTradeFieldsSection3({
    required this.price,
    required this.enabled,
    required this.widget,
    required this.onChangedCallback0,
  });

  final TextEditingController price;
  final bool enabled;
  final BusinessTradeFields widget;

  final void Function(String)? onChangedCallback0;

  @override
  Widget build(BuildContext context) {
    final price = this.price;
    final enabled = this.enabled;
    final widget = this.widget;
    final onChangedCallback0 = this.onChangedCallback0;
    return TextFormField(
      controller: price,
      enabled: enabled,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: onChangedCallback0,
      decoration: InputDecoration(
        labelText: widget.buying ? 'Ngân sách tối đa (VNĐ)' : 'Giá bán tham khảo (VNĐ)',
        helperText: 'Để trống nếu cần trao đổi giá với đối tác.',
      ),
    );
  }
}
