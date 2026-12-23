part of 'membership_package_panel.dart';

class _MembershipPackageSections extends StatelessWidget {
  const _MembershipPackageSections({
    required this.member,
    required this.historyFooter,
    required this.showPackages,
  });
  final MembershipRecord member;
  final Widget? historyFooter;
  final bool showPackages;
  @override
  Widget build(BuildContext context) => BlocBuilder<PackagePurchaseBloc, PackagePurchaseState>(
    builder: (context, state) {
      final bloc = context.read<PackagePurchaseBloc>();
      final benefits = context.watch<MembershipAllowancesBloc>().state;
      bool isPending(PackageSubscriptionView r) => r.subscription.status == 'PENDING';
      final pendingTerms = state.terms.where(isPending).toList();
      final now = DateTime.now();
      bool isScheduled(PackageSubscriptionView r) => r.subscription.isScheduledAt(now);

      final scheduledTerms = state.terms.where(isScheduled).toList()
        ..sort((a, b) => (a.subscription.startsAt ?? '').compareTo(b.subscription.startsAt ?? ''));
      final pastTerms = state.terms.where((r) => !isPending(r) && !isScheduled(r)).toList();
      final canBuy = const ['PENDING_FEE', 'ACTIVE', 'EXPIRED'].contains(member.status);
      final end = DateTime.tryParse((member.currentTermEndsAt ?? ''));
      final paidTermOpen = member.status == 'ACTIVE' && end != null && end.isAfter(now);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.busy) const LinearProgressIndicator(),
          if (state.failure != null)
            RecordError(
              failure: state.failure!,
              reload: () => bloc.add(PackagePurchaseLoadRequested()),
              message: workflowFailure(state.failure!),
            ),
          if (state.notice != null) InlineAlert(tone: AlertTone.warning, message: state.notice!),
          MembershipSections(
            // Without a running package there are no benefits yet: the next step is to pick one.
            needsPayment:
                showPackages ||
                pendingTerms.isNotEmpty ||
                const ['PENDING_FEE', 'EXPIRED'].contains(member.status),
            overview: [_MembershipPackageOverview(benefits: benefits)],
            packages: [
              _MembershipPackages(
                state: state,
                benefits: benefits,
                member: member,
                pendingTerms: pendingTerms,
                scheduledTerms: scheduledTerms,
                canBuy: canBuy,
                paidTermOpen: paidTermOpen,
                onRenew: () => renewCurrentMembership(context, bloc, benefits, state),
                onBuy: (offer) =>
                    _purchaseOffer(context, bloc, offer, member, benefits, paidTermOpen),
              ),
            ],
            history: [
              if (pastTerms.isNotEmpty || historyFooter != null) ...[
                const SizedBox(height: AppSpacing.s3),
                MembershipPackagePanelTermHistory(
                  terms: pastTerms,
                  busy: state.busy,
                  id: bloc.id,
                  footer: historyFooter,
                ),
              ],
              if (pastTerms.isEmpty && historyFooter == null)
                const Text('Chưa có lịch sử gói hội viên.'),
            ],
          ),
        ],
      );
    },
  );
}
