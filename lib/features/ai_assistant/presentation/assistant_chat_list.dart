import 'package:flutter/material.dart';
import '../../../app/theme/app_spacing.dart';
import 'bloc/assistant_bloc.dart';
import 'assistant_message_card.dart';
import 'assistant_status_notice.dart';

class AssistantChatList extends StatelessWidget {
  const AssistantChatList({super.key, required this.scroll, required this.state, this.onRetry});
  final ScrollController scroll;
  final AssistantState state;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => ListView(
    key: const ValueKey('assistant-messages'),
    controller: scroll,
    padding: const EdgeInsets.all(AppSpacing.screen),
    children: [
      AssistantAccessNotice(state: state),
      for (final message in state.messages) ...[
        AssistantMessageCard(key: ValueKey(message.id), message: message),
        if (message.delivery == AssistantDelivery.failed && message.id == state.messages.last.id)
          AssistantFailureNotice(state: state, onRetry: onRetry),
      ],
      if (state.failure != null && state.retryText == null) AssistantFailureNotice(state: state),
      if (state.pendingQuestion != null) AssistantWaiting(progress: state.readingProgress),
    ],
  );
}
