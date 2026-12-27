part of 'membership_package_panel.dart';

class _MembershipPackageOverview extends StatelessWidget {
  const _MembershipPackageOverview({required this.benefits, required this.stopped});
  final MembershipAllowancesState benefits;
  final bool stopped;
  @override
  Widget build(BuildContext context) {
    // The notice above the sections already says why; loading again would not help.
    if (stopped) {
      return Text(
        'Quyền lợi sẽ hiện lại khi được hoạt động trở lại.',
        style: AppTypography.bodyMedium,
      );
    }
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
