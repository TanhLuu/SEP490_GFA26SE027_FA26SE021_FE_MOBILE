part of 'connection_list_workspace.dart';

extension _ConnectionWorkspaceCards on _ConnectionWorkspaceState {
  Widget _card(Connection connection, bool busy, ConnectionSection section, bool last) {
    final scope = context.read<CommunityScopeBloc>().state;
    final own = ownCompanyId(context);
    final canInteract = scope.associations.any(
      (a) => a.membershipStatus == 'ACTIVE' && connection.tenantIds.contains(a.tenantId),
    );
    final currentTenant = scope.current?.tenantId ?? '';
    final tenantNames = scope.associations
        .where((a) => connection.tenantIds.contains(a.tenantId))
        .map((a) => a.name)
        .toList();
    final name = connection.counterpartName(own) ?? 'Doanh nghiệp';
    void detail([String? tab]) => open(
      '${networkingConnectionPath(connection.connectionId)}${tab == null ? '' : '?tab=$tab'}',
    );
    if (section == ConnectionSection.messages) {
      return DListRow(
        leading: CompanyAvatar(companyId: connection.counterpartOf(own), name: name, size: 44),
        title: name,
        titleLines: 1,
        lead: connection.status == 'BLOCKED'
            ? 'Đã chặn'
            : connection.status != 'CONNECTED'
            ? 'Không thể nhắn tin'
            : null,
        leadColor: AppColors.dangerAction,
        subtitle: [
          if (connection.status == 'CONNECTED') 'Mở cuộc trò chuyện',
          if (connection.lastMessageAt != null) when(connection.lastMessageAt),
        ].join(' · '),
        last: last,
        onTap: () => detail('messages'),
      );
    }
    Future<void> action(String command) async {
      if (command == 'withdraw' || command == 'decline') {
        if (!await confirmInvitationAction(context, command) || !mounted) return;
      }
      final ok = await context.read<ConnectionWorkspaceBloc>().ask(
        ConnectionWorkspaceTransitionRequested(connection, command),
      );
      if (!mounted || !ok) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            command == 'accept'
                ? 'Đã thêm đối tác vào danh bạ.'
                : command == 'withdraw'
                ? 'Đã thu hồi lời mời.'
                : 'Đã cập nhật kết nối.',
          ),
          action: command == 'accept'
              ? SnackBarAction(label: 'Nhắn tin ngay', onPressed: () => detail('messages'))
              : null,
        ),
      );
    }

    final small = FilledButton.styleFrom(
      minimumSize: const Size(0, 38),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      textStyle: AppTypography.bodySemiBold.copyWith(fontSize: 14),
    );
    final smallOutline = OutlinedButton.styleFrom(
      minimumSize: const Size(0, 38),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      textStyle: AppTypography.bodySemiBold.copyWith(fontSize: 14),
    );
    return InkWell(
      onTap: () => detail(section == ConnectionSection.contacts && canInteract ? 'messages' : null),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: last ? null : Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CompanyAvatar(companyId: connection.counterpartOf(own), name: name, size: 44),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CompanyName(
                          tenantId: currentTenant,
                          companyId: connection.counterpartOf(own),
                          name: connection.counterpartName(own),
                          style: AppTypography.bodyLarge.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (connection.partnerIndustries.isNotEmpty)
                          Text(
                            connection.partnerIndustries.join(' · '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodyMedium.copyWith(fontSize: 14),
                          ),
                        if (tenantNames.isNotEmpty)
                          Text(tenantNames.join(' · '), style: AppTypography.caption),
                        if (section == ConnectionSection.contacts && connection.unreadCount > 0)
                          Text(
                            '${connection.unreadCount} tin nhắn mới · ${when(connection.lastMessageAt)}',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.link,
                              fontWeight: FontWeight.w700,
                            ),
                          )
                        else if (section == ConnectionSection.contacts &&
                            connection.lastMessageAt != null)
                          Text(
                            'Tin nhắn gần nhất ${when(connection.lastMessageAt)}',
                            style: AppTypography.caption,
                          ),
                        if (section != ConnectionSection.contacts)
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text:
                                      connectionStatusLabels[connection.status] ??
                                      connection.status,
                                  style: TextStyle(
                                    color: dStatusColor(connection.status),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                TextSpan(text: ' · ${when(connection.requestedAt)}'),
                              ],
                            ),
                            style: AppTypography.caption,
                          ),
                        if (section != ConnectionSection.contacts &&
                            connection.sourcePostTitle != null)
                          Text(
                            'Từ bài: ${connection.sourcePostTitle}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodyMedium.copyWith(fontSize: 14),
                          ),
                      ],
                    ),
                  ),
                  // Tapping the row already opens the conversation, so there is no separate message button.
                  if (section == ConnectionSection.contacts && canInteract) ...[
                    PopupMenuButton<String>(
                      clipBehavior: Clip.antiAlias,
                      tooltip: 'Thao tác với đối tác',
                      icon: const Icon(Icons.more_horiz_rounded),
                      onSelected: (value) async {
                        if (value == 'info') {
                          open(networkingCompanyPath(connection.counterpartOf(own)));
                          return;
                        }
                        if (value == 'meetings') {
                          detail('meetings');
                          return;
                        }
                        final confirmed = await showConfirmSheet(
                          context,
                          title: value == 'close' ? 'Kết thúc kết nối?' : 'Chặn doanh nghiệp này?',
                          message:
                              'Hai bên sẽ không thể tiếp tục nhắn tin.${connection.cancellationWarning}',
                          confirmLabel: value == 'close' ? 'Kết thúc kết nối' : 'Chặn',
                        );
                        if (confirmed && mounted) await action(value);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'info', child: Text('Thông tin doanh nghiệp')),
                        PopupMenuItem(value: 'meetings', child: Text('Đặt lịch hẹn')),
                        PopupMenuItem(value: 'close', child: Text('Kết thúc kết nối')),
                        PopupMenuItem(value: 'block', child: Text('Chặn doanh nghiệp')),
                      ],
                    ),
                  ] else if (section == ConnectionSection.contacts)
                    Icon(Icons.chevron_right_rounded, color: AppColors.textPlaceholder),
                ],
              ),
              if (connection.requestMessage?.isNotEmpty == true &&
                  section != ConnectionSection.contacts)
                Padding(
                  padding: const EdgeInsets.fromLTRB(58, 10, 0, 0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: const BorderRadius.all(Radius.circular(14)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(connection.requestMessage!, style: AppTypography.bodyMedium),
                    ),
                  ),
                ),
              if (!canInteract && section != ConnectionSection.messages)
                Padding(
                  padding: const EdgeInsets.fromLTRB(58, 8, 0, 0),
                  child: Text(
                    'Cần tư cách hội viên đang hoạt động để tiếp tục giao thương.',
                    style: AppTypography.caption,
                  ),
                ),
              if (busy)
                const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator()),
              if (section == ConnectionSection.received)
                Padding(
                  padding: const EdgeInsets.fromLTRB(58, 12, 0, 0),
                  child: Row(
                    children: [
                      FilledButton(
                        style: small,
                        onPressed: busy || !canInteract ? null : () => action('accept'),
                        child: const Text('Chấp nhận'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        style: smallOutline,
                        onPressed: busy ? null : () => action('decline'),
                        child: const Text('Từ chối'),
                      ),
                    ],
                  ),
                ),
              if (section == ConnectionSection.sent)
                Padding(
                  padding: const EdgeInsets.fromLTRB(58, 10, 0, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton(
                      style: smallOutline,
                      onPressed: busy ? null : () => action('withdraw'),
                      child: const Text('Thu hồi lời mời'),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
