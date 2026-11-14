part of 'membership_intake_form.dart';

class _MembershipDirectoryResults extends StatelessWidget {
  const _MembershipDirectoryResults({
    required this.directory,
    required this.selected,
    required this.locked,
    required this.onSelect,
  });
  final AssociationDirectoryState directory;
  final String? selected;
  final bool locked;
  final ValueChanged<AssociationSummary> onSelect;
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (directory.loading) const LinearProgressIndicator(),
        if (directory.failure != null)
          RecordError(
            failure: directory.failure!,
            message: workflowFailure(directory.failure!),
            reload: () => context.read<AssociationDirectoryCubit>().load(more: directory.page > 0),
          ),
        if (directory.loaded &&
            !directory.loading &&
            directory.failure == null &&
            directory.items.isEmpty)
          Text('Không tìm thấy hiệp hội đang hoạt động phù hợp.', style: AppTypography.bodyMedium),
        for (final (index, association) in directory.items.indexed)
          MembershipDirectoryRow(
            association: association,
            selected: selected == association.tenantId,
            enabled: !locked && association.relationship == null,
            last: index == directory.items.length - 1,
            onTap: () => onSelect(association),
          ),
        if (directory.hasMore) _MembershipIntakeSection(locked: locked),
      ],
    );
  }
}
