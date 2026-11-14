import '../../../../core/utils/date_format.dart';
import '../../domain/package_offer.dart';

import '../../domain/allowance_field.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/record_widgets.dart';

import '../pages/membership_allowance_widgets.dart';
import '../pages/package_promotion.dart';

import '../pages/membership_package_panel_helpers.dart';

/// A package that can be bought or renewed: name, price per cycle, what it includes, the action.
class MembershipPackagePanelOfferCard extends StatelessWidget {
  const MembershipPackagePanelOfferCard({
    super.key,
    required this.offer,
    required this.fields,
    required this.current,
    required this.renewal,
    required this.paidTermOpen,
    required this.enabled,
    required this.onBuy,
  });
  final PackageOffer offer;
  final List<AllowanceField> fields;
  final bool current, renewal, paidTermOpen, enabled;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final price = num.tryParse('${offer.price}');
    final cycle = offer.billingCycle;
    return AppPanel(
      children: [
        Row(
          children: [
            Expanded(child: Text(offer.name, style: AppTypography.titleSmall)),
            if (current) const StatusBadge(label: 'Phiên bản mới', tone: StatusTone.info),
          ],
        ),
        if (price != null)
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: formatMoney(price, currency: 'đ'),
                  style: AppTypography.titleLarge.copyWith(fontSize: 24),
                ),
                if (cycle != null)
                  TextSpan(
                    text: ' / ${membershipPackagePanelCycle(cycle)}',
                    style: AppTypography.bodyMedium,
                  ),
              ],
            ),
          ),
        ExpansionTile(
          title: const Text('Xem quyền lợi'),
          children: packageAllowanceWidgets(offer, fields),
        ),
        PackagePromotionNote(package: offer, renewal: renewal),
        FilledButton(
          onPressed: enabled ? onBuy : null,
          child: Text(paidTermOpen ? 'Đổi sang gói này' : 'Chọn gói này'),
        ),
      ],
    );
  }
}
