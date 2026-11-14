part of 'connection_list_workspace.dart';

class _ConnectionDirectoryPreview extends StatelessWidget {
  const _ConnectionDirectoryPreview({
    required this.current,
    required this.cubit,
    required this.state,
  });

  final CommunityAssociation current;
  final ConnectionWorkspaceCubit cubit;
  final ConnectionWorkspaceState state;

  @override
  Widget build(BuildContext context) {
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
