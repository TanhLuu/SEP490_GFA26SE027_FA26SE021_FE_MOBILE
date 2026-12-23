import 'package:flutter/material.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/d_list.dart';
import '../../domain/networking_models.dart';
import '../../domain/trade_details.dart';
import '../../../../core/utils/vietnam_number.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';

/// "50.000 đ / kg" or "50.000.000 đ (tổng dự kiến)"; null when no price was given.
String? tradePrice(TradeDetails trade, String? unitName) => trade.price == null
    ? null
    : '${formatVietnamNumber(trade.price!)} đ${trade.priceBasis == 'PER_UNIT' ? ' / ${unitName ?? 'đơn vị'}' : ' (tổng dự kiến)'}';

/// Price and quantity on one line, for a post's card.
String tradeTerms(TradeDetails trade, String? unitName) => [
  tradePrice(trade, unitName) ?? 'Chưa ghi giá',
  if (trade.quantity != null) '${formatVietnamNumber(trade.quantity!)} ${unitName ?? ''}'.trim(),
].join(' · ');

class BusinessTradeDetails extends StatelessWidget {
  const BusinessTradeDetails({super.key, required this.need});
  final BusinessNeed need;
  @override
  Widget build(BuildContext context) {
    final t = need.trade;
    String number(num? value) => formatVietnamNumber(value!);
    final money = tradePrice(t, need.unitName) ?? 'Liên hệ trao đổi giá';
    final rows = <DFact>[
      (
        icon: Icons.payments_outlined,
        label: need.needType == 'BUY' ? 'Ngân sách dự kiến' : 'Giá tham khảo',
        value: money,
        onTap: null,
      ),
      (
        icon: Icons.inventory_2_outlined,
        label: need.needType == 'BUY' ? 'Số lượng cần mua' : 'Khả năng cung cấp',
        value: t.quantity == null
            ? 'Chưa cung cấp'
            : '${number(t.quantity)} ${need.unitName ?? ''}',
        onTap: null,
      ),
      if (need.needType == 'SELL' && t.minOrderQuantity != null)
        (
          icon: Icons.shopping_cart_outlined,
          label: 'Đơn tối thiểu',
          value: '${number(t.minOrderQuantity)} ${need.unitName ?? ''}',
          onTap: null,
        ),
      if (t.packContentQuantity != null)
        (
          icon: Icons.all_inbox_outlined,
          label: 'Quy cách đóng gói',
          value:
              '1 ${need.unitName ?? 'đơn vị'} = ${number(t.packContentQuantity)} ${need.packContentUnitName ?? ''}',
          onTap: null,
        ),
      (
        icon: Icons.straighten_rounded,
        label: 'Quy cách sản phẩm',
        value: t.specification ?? 'Chưa cung cấp',
        onTap: null,
      ),
      (
        icon: Icons.place_outlined,
        label: 'Địa điểm giao/triển khai',
        value: t.location ?? 'Chưa cung cấp',
        onTap: null,
      ),
      (
        icon: Icons.event_outlined,
        label: 'Thời gian giao/triển khai',
        value: t.requiredFrom == null && t.requiredUntil == null
            ? 'Chưa cung cấp'
            : '${t.requiredFrom == null ? '' : 'Từ ${when(t.requiredFrom)}'}${t.requiredUntil == null ? '' : ' đến ${when(t.requiredUntil)}'}',
        onTap: null,
      ),
    ];
    // Design D: the trade terms as one grouped list, the caveat under it.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DHeading('Thông tin giao thương'),
        DFactGroup(rows),
        const SizedBox(height: 8),
        Text(
          'Thông tin do doanh nghiệp tự khai, chưa được nền tảng xác minh. Hai bên cần trao đổi để xác nhận.',
          style: AppTypography.caption,
        ),
      ],
    );
  }
}
