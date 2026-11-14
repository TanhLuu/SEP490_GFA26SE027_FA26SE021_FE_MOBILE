part of 'business_trade_fields.dart';

class _BusinessTradeFieldsContent extends StatelessWidget {
  const _BusinessTradeFieldsContent({
    required this.minOrder,
    required this.enabled,
    required this.unitName,
  });

  final TextEditingController minOrder;
  final bool enabled;
  final String? unitName;

  @override
  Widget build(BuildContext context) {
    final minOrder = this.minOrder;
    final enabled = this.enabled;
    final unitName = this.unitName;
    return TextFormField(
      controller: minOrder,
      enabled: enabled,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: 'Đơn tối thiểu (tùy chọn)',
        helperText:
            'Lượng nhỏ nhất bạn nhận cho một đơn, tính theo ${unitName ?? 'đơn vị của bài'}.',
        helperMaxLines: 2,
      ),
    );
  }
}
