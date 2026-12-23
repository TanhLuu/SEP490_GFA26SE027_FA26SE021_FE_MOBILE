import 'invitation_confirmation.dart';
import 'connection_invitation.dart';
import 'package:bizconnect_mobile/features/networking/domain/connection_context.dart';
import 'package:flutter/material.dart';
import '../../../../core/widgets/d_list.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';

import '../../domain/networking_messages.dart';

import '../bloc/networking_blocs.dart';
import '../networking_paths.dart';
import '../networking_identity.dart';

import 'connection_partner_header.dart';
import 'connection_facts.dart';
import '../pages/connection_pages_helpers.dart';

class ConnectionOverview extends StatefulWidget {
  const ConnectionOverview({super.key, required this.state});
  final ConnectionDetailState state;

  @override
  State<ConnectionOverview> createState() => _OverviewState();
}

class _OverviewState extends State<ConnectionOverview> {
  Future<void> _run(String command, {String? confirmTitle, String? confirmMessage}) async {
    final bloc = context.read<ConnectionDetailBloc>();

    final version = widget.state.detail!.connection.version;
    if (command == 'withdraw' || command == 'decline') {
      if (!await confirmInvitationAction(context, command)) return;
    } else if (confirmTitle != null) {
      final confirmed = await showConfirmSheet(
        context,
        title: confirmTitle,
        message: confirmMessage ?? '',
        confirmLabel: 'Xác nhận',
      );
      if (!confirmed) return;
    }
    if (!mounted) return;
    await bloc.ask(ConnectionDetailTransitionRequested(command, expectedVersion: version));
  }

  Future<void> _clearHistory() async {
    final conversation = context.read<ConversationBloc>();
    final confirmed = await showConfirmSheet(
      context,
      title: 'Xóa lịch sử trò chuyện ở phía bạn?',
      message:
          'Toàn bộ lịch sử hiện có sẽ không còn hiển thị với tài khoản của bạn. Đối tác vẫn giữ lịch sử. Bạn vẫn kết nối và nhận tin nhắn mới.',
      confirmLabel: 'Xóa lịch sử',
    );
    if (!confirmed || !mounted) return;
    // Back to the conversation, where the result (or why it failed) is shown.
    Navigator.of(context).pop();
    await conversation.ask(ConversationClearHistoryRequested());
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final connection = state.detail!.connection;
    final own = ownCompanyId(context);
    final incoming = connection.incomingFor(own);
    final pending = connection.status == 'PENDING';
    final connected = connection.status == 'CONNECTED';
    final name = connection.counterpartName(own) ?? 'Đối tác';
    final chat = context.watch<ConversationBloc>().state;
    final actions = <Widget>[
      if (pending && !incoming)
        DActionRow(
          icon: Icons.undo_rounded,
          label: 'Thu hồi lời mời',
          onTap: state.busy ? null : () => _run('withdraw'),
        ),
      if (connection.status == 'BLOCKED' &&
          connection.blockedByCompanyId?.toLowerCase() == own.toLowerCase())
        DActionRow(
          icon: Icons.lock_open_rounded,
          label: 'Bỏ chặn',
          onTap: state.busy ? null : () => _run('unblock'),
        ),
      if (['CANCELLED', 'DECLINED', 'CLOSED'].contains(connection.status))
        DActionRow(
          icon: Icons.send_rounded,
          label: connection.coolingDown ? 'Kết nối từ ${when(connection.retryAt)}' : 'Kết nối',
          onTap: state.busy || connection.coolingDown
              ? null
              : () => invitePartner(context, connection, own),
        ),
      if (chat.conversation != null && chat.messages.isNotEmpty)
        DActionRow(
          icon: Icons.delete_sweep_outlined,
          label: 'Xóa lịch sử trò chuyện',
          danger: true,
          onTap: chat.sending ? null : _clearHistory,
        ),
      if (connected) _EndConnectionAction(state: state, run: _run),
      if (pending || connected) _BlockAction(state: state, run: _run),
    ];
    // Design D: who it is and where the connection stands, the facts on one fill, how it began,
    // the answer it waits for, then every other action as a quiet row.
    return RefreshIndicator(
      onRefresh: () => context.read<ConnectionDetailBloc>().ask(ConnectionDetailLoadRequested()),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          if (state.loading || state.busy) const LinearProgressIndicator(),
          ConnectionPartnerHeader(connection: connection, own: own, name: name),
          if (connection.status == 'UNAVAILABLE')
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                'Hiện không thể tiếp tục trao đổi với doanh nghiệp này.',
                style: AppTypography.bodyMedium,
              ),
            ),
          const SizedBox(height: 18),
          ConnectionFacts(incoming: incoming, connection: connection, own: own),
          if (connection.requestMessage?.isNotEmpty == true) ...[
            const DHeading('Lời nhắn'),
            Text(connection.requestMessage!, style: AppTypography.bodyLarge),
          ],
          if (state.detail!.contexts.isNotEmpty) ...[
            const DHeading('Bắt đầu từ'),
            for (final (index, item) in state.detail!.contexts.indexed)
              _ConnectionSourceRow(item: item, index: index, state: state),
          ],
          if (state.actionFailure != null) ...[
            const SizedBox(height: 12),
            InlineAlert(tone: AlertTone.danger, message: networkingMessage(state.actionFailure!)),
          ],
          if (pending && incoming) ...[
            const SizedBox(height: 20),
            _InvitationAnswerButtons(state: state, run: _run),
          ],
          if (actions.isNotEmpty) ...[const DHeading('Thao tác'), ...actions],
          const SizedBox(height: 12),
          Text(
            'Nội dung tin nhắn chỉ dành cho người đại diện của hai doanh nghiệp.',
            style: AppTypography.caption,
          ),
        ],
      ),
    );
  }
}

class _ConnectionSourceRow extends StatelessWidget {
  const _ConnectionSourceRow({required this.item, required this.index, required this.state});

  final ConnectionContext item;
  final int index;
  final ConnectionDetailState state;

  @override
  Widget build(BuildContext context) {
    return DListRow(
      title: switch (item.sourceType) {
        'DIRECT' => 'Kết nối trực tiếp',
        'BUSINESS_NEED' => 'Từ bài đăng B2B',
        'BUSINESS_CARD' => 'Từ danh thiếp',
        'INTRODUCTION' => 'Từ lời giới thiệu',
        'AI_RECOMMENDATION' => 'Từ gợi ý đối tác',
        _ => item.sourceType,
      },
      subtitle: when(item.createdAt),
      last: index == state.detail!.contexts.length - 1,
      onTap: item.sourceType == 'BUSINESS_NEED' && item.sourceRefId != null
          ? () => connectionOpenFromSheet(
              context,
              networkingNeedPath(item.sourceRefId!, tenantId: item.tenantId),
            )
          : null,
    );
  }
}

class _BlockAction extends StatelessWidget {
  const _BlockAction({required this.state, required this.run});

  final ConnectionDetailState state;
  final Future<void> Function(String, {String? confirmMessage, String? confirmTitle}) run;

  @override
  Widget build(BuildContext context) {
    return DActionRow(
      icon: Icons.block_rounded,
      label: 'Chặn doanh nghiệp',
      danger: true,
      onTap: state.busy
          ? null
          : () => run(
              'block',
              confirmTitle: 'Chặn doanh nghiệp này?',
              confirmMessage:
                  'Hai bên không thể gửi tin nhắn. Cuộc trò chuyện vẫn được giữ. Sau khi bỏ chặn, cả hai bên cần chờ 15 phút để gửi lời mời mới.${state.detail!.connection.cancellationWarning}',
            ),
    );
  }
}

class _EndConnectionAction extends StatelessWidget {
  const _EndConnectionAction({required this.state, required this.run});

  final ConnectionDetailState state;
  final Future<void> Function(String, {String? confirmMessage, String? confirmTitle}) run;

  @override
  Widget build(BuildContext context) {
    return DActionRow(
      icon: Icons.link_off_rounded,
      label: 'Kết thúc kết nối',
      danger: true,
      onTap: state.busy
          ? null
          : () => run(
              'close',
              confirmTitle: 'Kết thúc kết nối?',
              confirmMessage:
                  'Cuộc trò chuyện riêng sẽ đóng; hai bên không thể nhắn tin tiếp.${state.detail!.connection.cancellationWarning}',
            ),
    );
  }
}

class _InvitationAnswerButtons extends StatelessWidget {
  const _InvitationAnswerButtons({required this.state, required this.run});

  final ConnectionDetailState state;
  final Future<void> Function(String, {String? confirmMessage, String? confirmTitle}) run;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: state.busy ? null : () => run('decline'),
            child: const Text('Từ chối'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: LoadingButton(
            label: 'Chấp nhận',
            loading: state.busy,
            onPressed: () => run('accept'),
          ),
        ),
      ],
    );
  }
}
