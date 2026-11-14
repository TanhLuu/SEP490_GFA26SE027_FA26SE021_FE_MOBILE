import '../../../../core/utils/date_format.dart';
import '../../domain/package_subscription_view.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/inline_alert.dart';

import '../../../../core/widgets/record_widgets.dart';

import '../workflow_messages.dart';
import '../bloc/membership_allowances_cubit.dart';
import '../pages/membership_allowance_widgets.dart';
import '../pages/package_promotion.dart';

import '../bloc/package_purchase_cubit.dart';
import '../pages/membership_package_panel_helpers.dart';
import 'membership_package_panel_term_actions.dart';

class MembershipPackagePanelTermDetail extends StatelessWidget {
  const MembershipPackagePanelTermDetail({
    super.key,
    required this.item,
    required this.busy,
    required this.id,
    required this.scroll,
  });
  final PackageSubscriptionView item;
  final bool busy;
  final String id;
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) {
    final purchase = context.watch<PackagePurchaseCubit>().state;
    final current = purchase.terms.firstWhere(
      (entry) => entry.subscription.subscriptionId == item.subscription.subscriptionId,
      orElse: () => item,
    );
    final term = current.subscription;
    final offer = current.packageVersion;
    final status = term.status;
    final fields = context.watch<MembershipAllowancesCubit>().state.fields;
    final price = num.tryParse('${offer.price}') ?? 0;
    final paid = price - (num.tryParse('${term.discountAmount ?? 0}') ?? 0);
    final benefitLines = packageAllowanceWidgets(offer, fields);
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      children: [
        if (purchase.busy) const LinearProgressIndicator(),
        if (purchase.failure != null)
          InlineAlert(tone: AlertTone.danger, message: workflowFailure(purchase.failure!)),
        Row(
          children: [
            Expanded(
              child: Text(
                '${offer.name} · Phiên bản ${offer.version}',
                style: AppTypography.titleMedium,
              ),
            ),
            StatusBadge(label: statusLabel(status), tone: statusToneOf(status)),
          ],
        ),
        const SizedBox(height: AppSpacing.s4),
        Text(status == 'PAID' ? 'Đã thanh toán' : 'Số tiền', style: AppTypography.caption),
        Text(
          formatMoney(paid, currency: 'đ'),
          style: AppTypography.brandTitle.copyWith(fontWeight: FontWeight.w600, letterSpacing: -1),
        ),
        Text(
          'Giá gói ${formatMoney(price, currency: 'đ')}${offer.billingCycle == null ? '' : ' / ${membershipPackagePanelCycle(offer.billingCycle)}'}',
          style: AppTypography.bodyMedium,
        ),
        PurchaseDiscountNote(term: term, price: price),
        if (offer.description.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s2),
          Text(offer.description, style: AppTypography.caption),
        ],
        const SizedBox(height: AppSpacing.s3),
        RecordFacts(
          row: term.displayDates(),
          fields: const {
            'startsAt': 'Bắt đầu kỳ',
            'endsAt': 'Hết hạn kỳ',
            'dueAt': 'Hạn thanh toán',
          },
        ),
        if (benefitLines.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s4),
          Text('Quyền lợi trong gói', style: AppTypography.bodySemiBold),
          const SizedBox(height: AppSpacing.s2),
          ...benefitLines,
        ],
        const SizedBox(height: AppSpacing.s4),
        MembershipPackagePanelTermActions(term: term, busy: purchase.busy, id: id),
      ],
    );
  }
}
