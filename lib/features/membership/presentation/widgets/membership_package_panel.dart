import '../../../../core/utils/date_format.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../domain/package_offer.dart';

import 'membership_sections.dart';
import '../pages/membership_renewal_action.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/record_widgets.dart';

import '../../domain/membership_repository.dart';
import '../workflow_messages.dart';
import '../bloc/membership_allowances_cubit.dart';
import '../pages/membership_allowance_widgets.dart';
import '../pages/package_promotion.dart';
import '../pages/membership_package_review.dart';

import '../bloc/package_purchase_cubit.dart';
import 'membership_package_panel_pending_term.dart';
import '../pages/membership_package_panel_helpers.dart';
import 'membership_package_panel_package_panel_content.dart';
import 'membership_package_panel_offer_card.dart';
import 'membership_package_panel_term_history.dart';
part 'membership_package_content.dart';
part 'membership_packages.dart';
part 'membership_package_overview.dart';
part 'membership_offer_purchase.dart';

/// Package area of a membership: benefits in use, the bill waiting to be paid, packages to buy or
/// renew, and every past term grouped in one history list (a row each; tap for its details).
class MembershipPackagePanel extends StatelessWidget {
  const MembershipPackagePanel({
    super.key,
    required this.companyId,
    required this.member,
    this.historyFooter,
    this.onChanged,
  });
  final String companyId;
  final MembershipRecord member;

  /// Extra last row of the history card (the association membership history).
  final Widget? historyFooter;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) => PackagePurchaseCubit(
          context.read<MembershipRepository>(),
          companyId,
          member,
          onChanged: onChanged,
        )..load(),
      ),
      BlocProvider(
        create: (_) => MembershipAllowancesCubit(
          context.read<MembershipRepository>(),
          companyId,
          member.tenantId,
          member.status == 'ACTIVE',
        )..load(),
      ),
    ],
    child: _MembershipPackageContent(member: member, historyFooter: historyFooter),
  );
}

class _MembershipPackagePanelDetails extends StatelessWidget {
  const _MembershipPackagePanelDetails({
    required this.offer,
    required this.benefits,
    required this.member,
    required this.paidTermOpen,
    required this.onBuyCallback0,
    required this.state,
  });

  final PackageOffer offer;
  final MembershipAllowancesState benefits;
  final MembershipRecord member;
  final bool paidTermOpen;

  final void Function() onBuyCallback0;

  final PackagePurchaseState state;

  @override
  Widget build(BuildContext context) {
    final offer = this.offer;
    final benefits = this.benefits;
    final member = this.member;
    final paidTermOpen = this.paidTermOpen;
    final onBuyCallback0 = this.onBuyCallback0;
    final state = this.state;
    return MembershipPackagePanelOfferCard(
      offer: offer,
      fields: benefits.fields,
      current: member.packageId == offer.packageId,
      renewal: false,
      paidTermOpen: paidTermOpen,
      enabled: !state.busy && state.failure == null,
      onBuy: onBuyCallback0,
    );
  }
}

class _MembershipPackagePanelContent extends StatelessWidget {
  const _MembershipPackagePanelContent({required this.item});

  final PackageSubscriptionView item;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final item = this.item;
    return AppPanel(
      children: [
        const StatusBadge(label: 'Đã thanh toán kỳ tiếp theo', tone: StatusTone.success),
        Text(item.packageVersion.name, style: AppTypography.titleSmall),
        Text(
          'Bắt đầu từ ${membershipPackagePanelDay(item.subscription.startsAt)}. Quyền lợi hiện tại được giữ đến thời điểm đó.',
        ),
      ],
    );
  }
}
