part of 'business_trade_fields.dart';

class _BusinessTradeFieldsDetails extends StatelessWidget {
  const _BusinessTradeFieldsDetails({required this.specification, required this.enabled});

  final TextEditingController specification;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final specification = this.specification;
    final enabled = this.enabled;
    return TextFormField(
      controller: specification,
      enabled: enabled,
      maxLength: 300,
      decoration: const InputDecoration(
        labelText: 'Quy cách sản phẩm (tùy chọn)',
        hintText: 'Ví dụ: Ly giấy 12oz, 2 lớp, in logo 1 màu',
        helperText: 'Hiển thị cạnh bài của đối tác; hệ thống không tự so sánh.',
      ),
    );
  }
}
