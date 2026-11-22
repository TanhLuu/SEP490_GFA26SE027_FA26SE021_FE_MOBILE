import '../../domain/package_offer.dart';
import '../../domain/package_subscription.dart';

import '../../domain/package_promotion.dart';
import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

import '../../../../core/utils/date_format.dart';

num packagePayableAmount(PackageOffer package, {required bool renewal}) {
  final price = num.tryParse('${package.price}') ?? 0;
  final promo = package.promotion;
  final discount = num.tryParse('${promo?.discountFor(renewal) ?? 0}') ?? 0;
  return price - discount;
}

String describeDiscount(PackagePromotion promo) {
  final value = num.tryParse('${promo.discountValue}') ?? 0;
  final cap = num.tryParse('${promo.maxDiscountAmount ?? ''}');
  return promo.discountType == 'PERCENT'
      ? 'Giảm ${value % 1 == 0 ? value.toInt() : value}%${cap != null ? ' (tối đa ${formatMoney(cap, currency: 'đ')})' : ''}'
      : 'Giảm ${formatMoney(value, currency: 'đ')}';
}

/// Running promotion of a package: reduced price for this purchase kind, deadline and remaining uses.
class PackagePromotionNote extends StatelessWidget {
  const PackagePromotionNote({super.key, required this.package, required this.renewal});
  final PackageOffer package;
  final bool renewal;

  @override
  Widget build(BuildContext context) {
    final promo = package.promotion;
    if (promo == null) return const SizedBox.shrink();
    final data = promo;
    final price = num.tryParse('${package.price}') ?? 0;
    final discount = num.tryParse('${data.discountFor(renewal) ?? ''}');
    final end = formatDateTime(DateTime.tryParse(data.endsAt));
    final remaining = data.remainingRedemptions;
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.accentSurface, borderRadius: AppRadius.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${data.name} · ${describeDiscount(data)}', style: theme.textTheme.titleSmall),
          if (discount != null && discount > 0)
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: formatMoney(price, currency: 'đ'),
                    style: const TextStyle(decoration: TextDecoration.lineThrough),
                  ),
                  const TextSpan(text: '  '),
                  TextSpan(
                    text: formatMoney(price - discount, currency: 'đ'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: renewal ? ' khi gia hạn' : ' khi mua gói'),
                ],
              ),
            )
          else
            Text('Khuyến mãi chỉ áp dụng khi ${renewal ? 'mua gói mới' : 'gia hạn'}.'),
          Text(
            'Đến hết ${end ?? ''}${remaining != null ? ' · còn $remaining lượt' : ''}',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Promotion frozen on a purchase: what was taken off and what is left to pay.
class PurchaseDiscountNote extends StatelessWidget {
  const PurchaseDiscountNote({super.key, required this.term, required this.price});
  final PackageSubscription term;
  final num price;

  @override
  Widget build(BuildContext context) {
    final discount = num.tryParse('${term.discountAmount ?? 0}') ?? 0;
    if (discount <= 0) return const SizedBox.shrink();
    return Text(
      'Khuyến mãi ${term.promotionName}: -${formatMoney(discount, currency: 'đ')} · '
      'Phải trả ${formatMoney(price - discount, currency: 'đ')}',
    );
  }
}
