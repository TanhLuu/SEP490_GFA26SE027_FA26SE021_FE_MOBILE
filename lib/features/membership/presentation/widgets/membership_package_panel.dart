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
import '../bloc/membership_allowances_bloc.dart';
import 'membership_allowance_usage_list.dart';
import '../pages/package_promotion.dart';
import '../pages/membership_package_review.dart';

import '../bloc/package_purchase_bloc.dart';
import 'membership_package_panel_pending_term.dart';
import '../pages/membership_package_panel_helpers.dart';
import 'renew_package_button.dart';
import 'package_offer_card.dart';
import 'membership_package_panel_term_history.dart';
part 'membership_package_sections.dart';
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
    this.showPackages = false,
  });
  final String companyId;
  final MembershipRecord member;

  /// Extra last row of the history card (the association membership history).
  final Widget? historyFooter;
  final VoidCallback? onChanged;

  /// Opens on the packages whatever the membership's status.
  final bool showPackages;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) => PackagePurchaseBloc(
          context.read<MembershipRepository>(),
          companyId,
          member,
          onChanged: onChanged,
        )..add(PackagePurchaseLoadRequested()),
      ),
      BlocProvider(
        create: (_) => MembershipAllowancesBloc(
          context.read<MembershipRepository>(),
          companyId,
          member.tenantId,
          member.status == 'ACTIVE',
        )..add(const MembershipAllowancesLoadRequested()),
      ),
    ],
    child: _MembershipPackageSections(
      member: member,
      historyFooter: historyFooter,
      showPackages: showPackages,
    ),
  );
}

/// The server prices the member's own package as a renewal once a term of it was paid.
bool _isRenewalPrice(MembershipRecord member, PackageOffer offer) =>
    member.endsAt != null && member.packageId == offer.packageId;

class _PackageOfferEntry extends StatelessWidget {
  const _PackageOfferEntry({
    required this.offer,
    required this.benefits,
    required this.member,
    required this.paidTermOpen,
    required this.onBuy,
    required this.state,
  });

  final PackageOffer offer;
  final MembershipAllowancesState benefits;
  final MembershipRecord member;
  final bool paidTermOpen;
  final void Function() onBuy;
  final PackagePurchaseState state;

  @override
  Widget build(BuildContext context) {
    return PackageOfferCard(
      offer: offer,
      fields: benefits.fields,
      current: paidTermOpen && member.packageId == offer.packageId,
      renewal: _isRenewalPrice(member, offer),
      paidTermOpen: paidTermOpen,
      enabled: !state.busy,
      onBuy: onBuy,
    );
  }
}

class _ScheduledTermPanel extends StatelessWidget {
  const _ScheduledTermPanel({required this.item});

  final PackageSubscriptionView item;

  @override
  Widget build(BuildContext context) {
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
