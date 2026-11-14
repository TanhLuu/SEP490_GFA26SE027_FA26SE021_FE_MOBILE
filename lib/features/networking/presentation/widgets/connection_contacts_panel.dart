part of 'connection_list_workspace.dart';

class _ConnectionContactsPanel extends StatelessWidget {
  const _ConnectionContactsPanel({
    required this.search,
    required this.filter,
    required this.scope,
    required this.tenantId,
    required this.changeAssociation,
    required this.state,
    required this.current,
    required this.contacts,
    required this.ended,
    required this.card,
    required this.openDirectory,
  });
  final TextEditingController search;
  final VoidCallback filter, openDirectory;
  final CommunityScopeState scope;
  final String? tenantId;
  final ValueChanged<String> changeAssociation;
  final ConnectionWorkspaceState state;
  final CommunityAssociation? current;
  final Widget contacts;
  final List<Connection> ended;
  final Widget Function(Connection, bool) card;
  @override
  Widget build(BuildContext context) {
    final tenantId = this.tenantId;
    final current = this.current;
    final bloc = context.read<ConnectionWorkspaceBloc>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PartnerSearchField(search: search, filter: filter),
        if (scope.associations.length > 1) ...[
          const SizedBox(height: 12),
          _ConnectionAssociationFilter(
            tenantId: tenantId,
            scope: scope,
            onChanged: changeAssociation,
          ),
        ],
        const SizedBox(height: 4),
        Text(
          'Đối tác đã chấp nhận kết nối. Chạm một đối tác để nhắn tin.',
          style: AppTypography.caption,
        ),
        contacts,
        if (state.list(ConnectionSection.contacts).isEmpty && current != null)
          DActionRow(
            icon: Icons.person_add_alt_1_outlined,
            label: 'Tìm đối tác trong ${current.name}',
            onTap: () => openDirectory(),
          ),
        // Conversations kept after a connection ended or was blocked.
        if (ended.isNotEmpty) ...[
          const DHeading('Trò chuyện cũ'),
          Text(
            'Kết nối đã kết thúc hoặc bị chặn; tin nhắn cũ vẫn được giữ.',
            style: AppTypography.caption,
          ),
          for (final (index, connection) in ended.indexed)
            card(connection, index == ended.length - 1),
        ],
        if (state.list(ConnectionSection.messages).hasMore)
          TextButton(
            onPressed: state.list(ConnectionSection.messages).loading
                ? null
                : () => bloc.add(
                    const ConnectionWorkspaceLoadRequested(ConnectionSection.messages, more: true),
                  ),
            child: const Text('Xem thêm trò chuyện cũ'),
          ),
      ],
    );
  }
}
