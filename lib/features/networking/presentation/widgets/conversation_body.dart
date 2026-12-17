import 'invitation_confirmation.dart';
import 'connection_invitation.dart';
import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_alert.dart';

import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';
import '../bloc/networking_blocs.dart';
import 'chat_attachments.dart';
import 'conversation_footer.dart';
import 'conversation_composer.dart';
import 'conversation_messages.dart';

class ConversationBody extends StatelessWidget {
  const ConversationBody({
    super.key,
    required this.state,
    required this.connection,
    required this.own,
    required this.scroll,
    required this.draft,
    required this.inputFocus,
    required this.onInputKey,
    required this.onSend,
    required this.onPick,
    required this.onRemove,
    required this.onImageLoaded,
    required this.onLoadOlder,
    required this.onLatest,
    required this.newMessages,
    required this.picking,
    required this.attachmentError,
    required this.files,
  });
  final ConversationState state;
  final Connection connection;
  final String own;
  final ScrollController scroll;
  final TextEditingController draft;
  final FocusNode inputFocus;
  final KeyEventResult Function(FocusNode, KeyEvent) onInputKey;
  final VoidCallback onSend, onImageLoaded, onLatest;
  final ValueChanged<String> onPick;
  final ValueChanged<ChatDraftFile> onRemove;
  final Future<void> Function() onLoadOlder;
  final bool newMessages, picking;
  final String? attachmentError;
  final List<ChatDraftFile> files;

  @override
  Widget build(BuildContext context) {
    final live = connection.status == 'CONNECTED';
    return Column(
      children: [
        if (state.conversation != null && state.messages.isNotEmpty)
          _ClearConversationHistory(sending: state.sending),
        Expanded(
          child: ConversationMessages(
            state: state,
            live: live,
            ownCompanyId: own,
            scroll: scroll,
            onLoadOlder: onLoadOlder,
            onImageLoaded: onImageLoaded,
          ),
        ),
        if (state.actionFailure != null)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.s2),
            child: InlineAlert(
              tone: AlertTone.danger,
              message: networkingMessage(state.actionFailure!),
            ),
          ),
        if (newMessages) TextButton(onPressed: onLatest, child: const Text('Tin nhắn mới')),
        if (!live) _ConversationAvailability(connection: connection, own: own),
        if (attachmentError != null && live)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.s2),
            child: InlineAlert(tone: AlertTone.danger, message: attachmentError!),
          ),
        if (files.isNotEmpty && live)
          ChatDraftFiles(files: files, busy: state.sending, onRemove: onRemove),
        if (state.conversation != null && live)
          ConversationComposer(
            draft: draft,
            inputFocus: inputFocus,
            onInputKey: onInputKey,
            onSend: onSend,
            onPick: onPick,
            picking: picking,
            sending: state.sending,
            hasFiles: files.isNotEmpty,
          ),
      ],
    );
  }
}

class _ClearConversationHistory extends StatelessWidget {
  const _ClearConversationHistory({required this.sending});
  final bool sending;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    child: TextButton(
      onPressed: sending
          ? null
          : () async {
              final confirmed = await showConfirmSheet(
                context,
                title: 'Xóa lịch sử trò chuyện ở phía bạn?',
                message:
                    'Toàn bộ lịch sử hiện có sẽ không còn hiển thị với tài khoản của bạn. Đối tác vẫn giữ lịch sử. Bạn vẫn kết nối và nhận tin nhắn mới.',
                confirmLabel: 'Xóa lịch sử',
              );
              if (confirmed && context.mounted) {
                await context.read<ConversationBloc>().ask(ConversationClearHistoryRequested());
              }
            },
      child: const Text('Xóa lịch sử trò chuyện'),
    ),
  );
}

class _ConversationAvailability extends StatelessWidget {
  const _ConversationAvailability({required this.connection, required this.own});
  final Connection connection;
  final String own;
  @override
  Widget build(BuildContext context) {
    final detail = context.watch<ConnectionDetailBloc>().state;

    return ConversationFooter(
      blockedByMe:
          connection.status == 'BLOCKED' &&
          connection.blockedByCompanyId?.toLowerCase() == own.toLowerCase(),
      connection: connection,
      pending: connection.status == 'PENDING',
      incoming: connection.incomingFor(own),
      detail: detail,
      canRequest: ['CLOSED', 'CANCELLED', 'DECLINED'].contains(connection.status),
      invite: () => invitePartner(context, connection, own),
      transition: (command) async {
        if (command == 'withdraw' || command == 'decline') {
          if (!await confirmInvitationAction(context, command) || !context.mounted) return;
        }
        await context.read<ConnectionDetailBloc>().ask(
          ConnectionDetailTransitionRequested(command, expectedVersion: connection.version),
        );
      },
    );
  }
}
