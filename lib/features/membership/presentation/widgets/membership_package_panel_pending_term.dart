import '../../../../core/utils/date_format.dart';
import '../../domain/package_subscription_view.dart';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import '../pages/membership_package_panel_helpers.dart';
import 'membership_package_panel_term_actions.dart';

/// The bill of a term not paid yet, kept above everything else with its action.
class MembershipPackagePanelPendingTerm extends StatelessWidget {
  const MembershipPackagePanelPendingTerm({
    super.key,
    required this.item,
    required this.busy,
    required this.id,
  });
  final PackageSubscriptionView item;
  final bool busy;
  final String id;

  @override
  Widget build(BuildContext context) {
    final term = item.subscription;
    final offer = item.packageVersion;
    final price = num.tryParse('${offer.price}') ?? 0;
    final discount = num.tryParse('${term.discountAmount ?? 0}') ?? 0;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.s4),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.accentSurface,
        borderRadius: AppRadius.xl,
        border: Border.all(color: AppColors.warningBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'KHOẢN CHỜ THANH TOÁN',
            style: AppTypography.eyebrow.copyWith(fontWeight: FontWeight.w700),
          ),
          if (term.operation == 'CHANGE_PLAN')
            const Text(
              'Đổi gói ngay sau xác nhận thanh toán. Gói cũ vẫn hoạt động trước khi thanh toán thành công.',
            ),
          const SizedBox(height: 6),
          Text(offer.name, style: AppTypography.titleSmall),
          const SizedBox(height: 2),
          Text(
            '${formatMoney(price - discount, currency: 'đ')} · Chờ thanh toán đến ${membershipPackagePanelDeadline(term.dueAt)}',
            style: AppTypography.bodyMedium.copyWith(color: AppColors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.s3),
          MembershipPackagePanelTermActions(term: term, busy: busy, id: id),
          TextButton(
            onPressed: () => membershipPackagePanelShowTerm(context, item, busy: busy, id: id),
            child: const Text('Xem chi tiết'),
          ),
        ],
      ),
    );
  }
}
