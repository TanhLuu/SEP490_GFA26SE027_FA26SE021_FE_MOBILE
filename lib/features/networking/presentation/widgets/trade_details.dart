import 'package:flutter/material.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../domain/networking_models.dart';
import '../../../community/presentation/widgets/community_widgets.dart';

class BusinessTradeDetails extends StatelessWidget {
  const BusinessTradeDetails({super.key, required this.need});
  final BusinessNeed need;
  @override
  Widget build(BuildContext context) {
    final t = need.trade;
    String number(num? value) {
      final parts = value.toString().split('.');
      final whole = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');
      return '$whole${parts.length > 1 && parts[1] != '0' ? ',${parts[1]}' : ''}';
    }

    final money = t.price == null
        ? 'Liên hệ trao đổi giá'
        : '${number(t.price)} đ${t.priceBasis == 'PER_UNIT' ? ' / ${need.unitName ?? 'đơn vị'}' : ' (tổng dự kiến)'}';
    final rows = <String, String>{
      need.needType == 'BUY' ? 'Ngân sách dự kiến' : 'Giá tham khảo': money,
      need.needType == 'BUY' ? 'Số lượng cần mua' : 'Khả năng cung cấp': t.quantity == null
          ? 'Chưa cung cấp'
          : '${number(t.quantity)} ${need.unitName ?? ''}',
      if (need.needType == 'SELL' && t.minOrderQuantity != null)
        'Đơn tối thiểu': '${number(t.minOrderQuantity)} ${need.unitName ?? ''}',
      if (t.packContentQuantity != null)
        'Quy cách đóng gói':
            '1 ${need.unitName ?? 'đơn vị'} = ${number(t.packContentQuantity)} ${need.packContentUnitName ?? ''}',
      'Quy cách sản phẩm': t.specification ?? 'Chưa cung cấp',
      'Địa điểm giao/triển khai': t.location ?? 'Chưa cung cấp',
      'Thời gian giao/triển khai': t.requiredFrom == null && t.requiredUntil == null
          ? 'Chưa cung cấp'
          : '${t.requiredFrom == null ? '' : 'Từ ${when(t.requiredFrom)}'}${t.requiredUntil == null ? '' : ' đến ${when(t.requiredUntil)}'}',
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Thông tin giao thương', style: Theme.of(context).textTheme.titleMedium),
            for (final row in rows.entries)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(row.key, style: Theme.of(context).textTheme.labelMedium),
                    Text(row.value),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.s3),
            const Text(
              'Thông tin do doanh nghiệp tự khai, chưa được nền tảng xác minh. Hai bên cần trao đổi để xác nhận.',
            ),
          ],
        ),
      ),
    );
  }
}
