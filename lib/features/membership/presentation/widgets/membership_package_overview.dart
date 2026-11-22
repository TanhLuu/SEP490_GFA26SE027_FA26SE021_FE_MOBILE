part of 'membership_package_panel.dart';

class _MembershipPackageOverview extends StatelessWidget {
  const _MembershipPackageOverview({required this.benefits});
  final MembershipAllowancesState benefits;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (benefits.busy || benefits.failure != null || benefits.usage.isNotEmpty) ...[
          if (benefits.busy) const LinearProgressIndicator(),
          if (benefits.failure != null)
            RecordError(
              failure: benefits.failure!,
              reload: () => context.read<MembershipAllowancesBloc>().add(
                const MembershipAllowancesLoadRequested(),
              ),
              message: workflowFailure(benefits.failure!),
            ),
          if (benefits.usage.isNotEmpty) MembershipAllowanceUsageList(usage: benefits.usage),
          const SizedBox(height: AppSpacing.s5),
        ],

        if (!benefits.busy && benefits.failure == null && benefits.usage.isEmpty)
          const Text('Chưa có quyền lợi đang sử dụng.'),
      ],
    );
  }
}
