part of 'business_trade_fields.dart';

class _BusinessTradeFieldsSection extends StatelessWidget {
  const _BusinessTradeFieldsSection({required this.location, required this.enabled});

  final TextEditingController location;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final location = this.location;
    final enabled = this.enabled;
    return TextFormField(
      controller: location,
      enabled: enabled,
      maxLength: 300,
      decoration: const InputDecoration(
        labelText: 'Địa điểm giao/triển khai',
        helperText: 'Thông tin giao nhận, không dùng để ghép đối tác.',
      ),
    );
  }
}
