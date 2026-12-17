import 'invitation_confirmation.dart';
import 'package:bizconnect_mobile/features/community/domain/community_association.dart';

import 'package:bizconnect_mobile/features/company/company_api.dart';
import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/app_ui.dart';
import '../../../../core/widgets/d_list.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';

import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';
import '../bloc/connection_workspace_bloc.dart';
import '../networking_identity.dart';
import '../networking_paths.dart';
import '../pages/company_name.dart';
import '../pages/discovery_pages.dart' show DirectoryPreview;
import '../../../../app/router/business_shell.dart';

part 'connection_workspace_cards.dart';
part 'connection_tabs.dart';
part 'connection_association_filter.dart';
part 'connection_directory_preview.dart';
part 'partner_search_field.dart';
part 'connection_contacts_panel.dart';

class ConnectionListWorkspace extends StatefulWidget {
  const ConnectionListWorkspace({super.key});
  @override
  State<ConnectionListWorkspace> createState() => _ConnectionWorkspaceState();
}

class _ConnectionWorkspaceState extends State<ConnectionListWorkspace> {
  late final AppLifecycleListener _lifecycle;
  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (mounted) {
          context.read<ConnectionWorkspaceBloc>().add(ConnectionWorkspaceRefreshRequested());
        }
      },
    );
  }

  final search = TextEditingController();
  int tab = 0;
  String? tenantId;
  @override
  void dispose() {
    _lifecycle.dispose();
    search.dispose();
    super.dispose();
  }

  Future<void> open(String path) async {
    await context.push(path);
    if (mounted) {
      await context.read<ConnectionWorkspaceBloc>().ask(
        ConnectionWorkspaceRefreshRequested(
          sections: path.contains('?tab=messages')
              ? {ConnectionSection.messages, ConnectionSection.contacts}
              : null,
        ),
      );
    }
  }

  void filter() => context.read<ConnectionWorkspaceBloc>().add(
    ConnectionWorkspaceSearchRequested(search.text, tenantId),
  );

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ConnectionWorkspaceBloc, ConnectionWorkspaceState>(
        builder: (context, state) {
          final bloc = context.read<ConnectionWorkspaceBloc>();
          final scope = context.watch<CommunityScopeBloc>().state;
          final current = scope.current;
          final received = state.list(ConnectionSection.received).total;
          void changeAssociation(String value) {
            setState(() => tenantId = value == '' ? null : value);
            filter();
          }

          void changeTab(int value) {
            setState(() => tab = value);
            if (value == 1) {
              bloc.add(
                const ConnectionWorkspaceLoadRequested(ConnectionSection.sent, ifStale: true),
              );
              bloc.add(
                const ConnectionWorkspaceLoadRequested(ConnectionSection.received, ifStale: true),
              );
            } else {
              bloc.add(
                const ConnectionWorkspaceLoadRequested(ConnectionSection.contacts, ifStale: true),
              );
              bloc.add(
                const ConnectionWorkspaceLoadRequested(ConnectionSection.messages, ifStale: true),
              );
            }
          }

          return Scaffold(
            appBar: businessAppBar(context, AppBar(title: const Text('Kết nối'))),
            body: RefreshIndicator(
              onRefresh: () => bloc.ask(ConnectionWorkspaceRefreshRequested()),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                children: [
                  // Design D: partners (each one opens its conversation) and invitations.
                  _ConnectionTabs(received: received, tab: tab, onChanged: changeTab),
                  const SizedBox(height: 14),
                  if (state.failure != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.s3),
                      child: InlineAlert(
                        tone: AlertTone.danger,
                        message: networkingMessage(state.failure!),
                      ),
                    ),
                  if (tab == 0) ...[
                    _ConnectionContactsPanel(
                      search: search,
                      filter: filter,
                      scope: scope,
                      tenantId: tenantId,
                      changeAssociation: changeAssociation,
                      state: state,
                      current: current,
                      contacts: _section(state, ConnectionSection.contacts),
                      ended: _ended(state),
                      card: (connection, last) => _card(
                        connection,
                        state.busy.contains(connection.connectionId),
                        ConnectionSection.messages,
                        last,
                      ),
                      openDirectory: () => open(networkingCompaniesPath),
                    ),
                  ] else ...[
                    const DHeading('Cần bạn phản hồi', top: 4),
                    _section(state, ConnectionSection.received),
                    const DHeading('Bạn đã gửi'),
                    _section(state, ConnectionSection.sent),
                    // The association's directory, to invite more partners from here.
                    if (current != null) ...[
                      const DHeading('Danh bạ hội viên'),
                      Text(
                        'Doanh nghiệp trong ${current.name} bạn có thể gửi lời mời kết nối.',
                        style: AppTypography.caption,
                      ),
                      // Rebuilt whenever an invitation is sent, withdrawn or answered, so each
                      // business shows its current state.
                      _ConnectionDirectoryPreview(current: current, bloc: bloc, state: state),
                    ],
                  ],
                ],
              ),
            ),
          );
        },
      );

  List<Connection> _ended(ConnectionWorkspaceState state) => state
      .list(ConnectionSection.messages)
      .items
      .where((c) => c.status != 'CONNECTED' && c.status != 'PENDING')
      .toList();

  Widget _section(ConnectionWorkspaceState state, ConnectionSection section) {
    final list = state.list(section);
    final bloc = context.read<ConnectionWorkspaceBloc>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (list.loading)
          const Padding(padding: EdgeInsets.all(AppSpacing.s3), child: LinearProgressIndicator()),
        if (list.failure != null)
          FailureNotice(
            failure: list.failure!,
            message: networkingMessage(list.failure!),
            onRetry: () => bloc.add(ConnectionWorkspaceLoadRequested(section)),
          ),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text(switch (section) {
              ConnectionSection.contacts =>
                'Chưa có đối tác trong danh bạ. Gửi lời mời kết nối; đối tác xuất hiện ở đây khi chấp nhận.',
              ConnectionSection.received => 'Không có lời mời cần phản hồi.',
              ConnectionSection.sent => 'Chưa có lời mời đang gửi.',
              ConnectionSection.messages =>
                'Chưa có cuộc trò chuyện. Kéo xuống để cập nhật danh sách.',
            }, style: AppTypography.bodyMedium),
          ),
        for (final (index, connection) in list.items.indexed)
          _card(
            connection,
            state.busy.contains(connection.connectionId),
            section,
            index == list.items.length - 1 && !list.hasMore,
          ),
        if (list.hasMore)
          TextButton(
            onPressed: list.loading
                ? null
                : () => bloc.add(ConnectionWorkspaceLoadRequested(section, more: true)),
            child: const Text('Xem thêm'),
          ),
      ],
    );
  }
}
