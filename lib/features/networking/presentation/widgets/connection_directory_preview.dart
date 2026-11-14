part of 'connection_list_workspace.dart';

class _ConnectionWorkspaceDetails extends StatelessWidget {
  const _ConnectionWorkspaceDetails({
    required this.current,
    required this.cubit,
    required this.state,
  });

  final CommunityAssociation current;
  final ConnectionWorkspaceCubit cubit;

  final ConnectionWorkspaceState state;

  @override
  Widget build(BuildContext context) {
    final current = this.current;
    final cubit = this.cubit;
    final state = this.state;
    return DirectoryPreview(
      key: ValueKey(
        '${current.tenantId}|${[for (final section in ConnectionSection.values)
          for (final c in state.list(section).items) '${c.connectionId}:${c.status}'].join(',')}',
      ),
      tenantId: current.tenantId,
      onChanged: () => cubit.refresh(),
    );
  }
}
