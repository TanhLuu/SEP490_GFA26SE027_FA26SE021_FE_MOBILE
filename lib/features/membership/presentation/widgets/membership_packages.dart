part of 'membership_package_panel.dart';

class _MembershipPackages extends StatelessWidget {
  const _MembershipPackages({
    required this.state,
    required this.benefits,
    required this.member,
    required this.pendingTerms,
    required this.scheduledTerms,
    required this.canBuy,
    required this.stopped,
    required this.paidTermOpen,
    required this.onRenew,
    required this.onBuy,
  });
  final PackagePurchaseState state;
  final MembershipAllowancesState benefits;
  final MembershipRecord member;
  final List<PackageSubscriptionView> pendingTerms, scheduledTerms;
  final bool canBuy, stopped, paidTermOpen;
  final VoidCallback onRenew;
  final ValueChanged<PackageOffer> onBuy;
  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PackagePurchaseBloc>();
    // Renewal is offered only where the server accepts it: an active or expired membership with a package.
    final canRenew =
        member.packageId != null && const ['ACTIVE', 'EXPIRED'].contains(member.status);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in pendingTerms)
          MembershipPackagePanelPendingTerm(item: item, busy: state.busy, id: bloc.id),
        for (final item in scheduledTerms) _ScheduledTermPanel(item: item),
        if (canBuy && pendingTerms.isEmpty && scheduledTerms.isEmpty) ...[
          if (canRenew) RenewPackageButton(busy: state.busy, onRenew: onRenew),
          SectionTitle(paidTermOpen || canRenew ? 'Khám phá gói khác' : 'Chọn gói hội viên'),
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.s3),
            child: Text(
              'Yêu cầu mới có hạn thanh toán 1 giờ. Gia hạn nối tiếp kỳ đang dùng; đổi gói áp dụng ngay sau xác nhận thanh toán.',
              style: AppTypography.caption,
            ),
          ),
          if (!state.busy && state.failure == null && state.offers.isEmpty)
            const EmptyBlock(
              icon: Icons.inventory_2_outlined,
              title: 'Hiệp hội chưa mở bán gói hội viên.',
            ),
          for (final offer in state.offers.where(
            // The member's own package is bought again with the renew button; while a term runs, a newer
            // version of it can also be switched to right away.
            (offer) =>
                offer.packageId != member.packageId ||
                (paidTermOpen
                    ? state.terms.any(
                        (r) =>
                            r.subscription.billingInvoiceId == member.billingInvoiceId &&
                            r.subscription.packageVersionId != offer.currentVersionId,
                      )
                    : !canRenew),
          ))
            _PackageOfferEntry(
              offer: offer,
              benefits: benefits,
              member: member,
              paidTermOpen: paidTermOpen,
              onBuy: () => onBuy(offer),
              state: state,
            ),
        ] else if (member.status == 'SUSPENDED')
          Text(
            'Tư cách hội viên đang tạm ngưng nên chưa mua hoặc gia hạn được gói. '
            'Xem lý do ở mục Lịch sử và liên hệ hiệp hội.',
            style: AppTypography.bodyMedium,
          )
        else if (stopped)
          Text(
            'Danh sách gói sẽ hiện lại khi được hoạt động trở lại.',
            style: AppTypography.bodyMedium,
          )
        else if (!state.busy &&
            state.failure == null &&
            state.offers.isEmpty &&
            pendingTerms.isEmpty)
          Text('Hiệp hội chưa mở bán gói hội viên.', style: AppTypography.caption),
      ],
    );
  }
}
