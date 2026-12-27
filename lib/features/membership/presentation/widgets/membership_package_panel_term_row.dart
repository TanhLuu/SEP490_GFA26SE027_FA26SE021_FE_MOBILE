import '../../../../core/utils/date_format.dart';
import '../../domain/package_subscription_view.dart';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/record_widgets.dart';

import '../pages/membership_package_panel_helpers.dart';

/// One term: package, period and amount on the left, its status on the right.
class MembershipPackagePanelTermRow extends StatelessWidget {
  const MembershipPackagePanelTermRow({super.key, required this.item, required this.onTap});
  final PackageSubscriptionView item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final term = item.subscription;
    final offer = item.packageVersion;
    final status = term.status;
    final price = num.tryParse('${offer.price}') ?? 0;
    final discount = num.tryParse('${term.discountAmount ?? 0}') ?? 0;
    final kind = term.operation == 'CHANGE_PLAN'
        ? 'Đổi gói'
        : const {'RENEWAL': 'Gia hạn', 'NEW_PURCHASE': 'Mua mới'}[term.purchaseKind];
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    kind == null ? offer.name : '${offer.name} · $kind',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySemiBold,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    term.startsAt == null
                        ? formatMoney(price - discount, currency: 'đ')
                        : '${membershipPackagePanelDay(term.startsAt)} – ${membershipPackagePanelDay(term.endsAt)} · ${formatMoney(price - discount, currency: 'đ')}',
                    style: AppTypography.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s2),
            StatusBadge(
              label: term.replacedAt != null ? 'Đã kết thúc sớm' : statusLabel(status),
              tone: term.replacedAt != null ? StatusTone.neutral : statusToneOf(status),
            ),
            Icon(Icons.chevron_right_rounded, color: AppColors.textPlaceholder),
          ],
        ),
      ),
    );
  }
}
