part of 'membership_package_panel.dart';

class _MembershipPackages extends StatelessWidget {
  const _MembershipPackages({
    required this.state,
    required this.benefits,
    required this.member,
    required this.pendingTerms,
    required this.scheduledTerms,
    required this.canBuy,
    required this.paidTermOpen,
    required this.onRenew,
    required this.onBuy,
  });
  final PackagePurchaseState state;
  final MembershipAllowancesState benefits;
  final MembershipRecord member;
  final List<PackageSubscriptionView> pendingTerms, scheduledTerms;
  final bool canBuy, paidTermOpen;
  final VoidCallback onRenew;
  final ValueChanged<PackageOffer> onBuy;
  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PackagePurchaseBloc>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in pendingTerms)
          MembershipPackagePanelPendingTerm(item: item, busy: state.busy, id: bloc.id),
        for (final item in scheduledTerms) _ScheduledTermPanel(item: item),
        if (canBuy && pendingTerms.isEmpty && scheduledTerms.isEmpty) ...[
          // Renewal is offered only where the server accepts it: an active or expired membership with a package.
          if (member.packageId != null && const ['ACTIVE', 'EXPIRED'].contains(member.status))
            RenewPackageButton(busy: state.busy, onRenew: onRenew),
          SectionTitle(paidTermOpen ? 'Khám phá gói khác' : 'Chọn gói hội viên'),
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.s3),
            child: Text(
              'Yêu cầu mới có hạn thanh toán 2 giờ. Gia hạn nối tiếp kỳ đang dùng; đổi gói áp dụng ngay sau xác nhận thanh toán.',
              style: AppTypography.caption,
            ),
          ),
          if (!state.busy && state.offers.isEmpty)
            const EmptyBlock(
              icon: Icons.inventory_2_outlined,
              title: 'Hiệp hội chưa mở bán gói hội viên.',
            ),
          for (final offer in state.offers.where(
            (offer) =>
                !paidTermOpen ||
                offer.packageId != member.packageId ||
                state.terms.any(
                  (r) =>
                      r.subscription.billingInvoiceId == member.billingInvoiceId &&
                      r.subscription.packageVersionId != offer.currentVersionId,
                ),
          ))
            _PackageOfferEntry(
              offer: offer,
              benefits: benefits,
              member: member,
              paidTermOpen: paidTermOpen,
              onBuy: () => onBuy(offer),
              state: state,
            ),
        ] else if (!state.busy && state.offers.isEmpty && pendingTerms.isEmpty)
          Text('Hiệp hội chưa mở bán gói hội viên.', style: AppTypography.caption),
      ],
    );
  }
}
