import 'package:flutter/material.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/router/business_shell.dart';
import 'bloc/assistant_bloc.dart';
import 'assistant_chat_actions.dart';
import 'assistant_chat_list.dart';
import 'assistant_welcome.dart';
import 'assistant_document_control.dart';

class AssistantChatScaffold extends StatelessWidget {
  const AssistantChatScaffold({
    super.key,
    required this.associationName,
    required this.state,
    required this.controller,
    required this.focus,
    required this.scroll,
    required this.showLatest,
    required this.onSend,
    required this.onRetry,
    required this.onLatest,
    required this.onInformation,
    required this.onPick,
  });
  final String associationName;
  final AssistantState state;
  final TextEditingController controller;
  final FocusNode focus;
  final ScrollController scroll;
  final bool showLatest;
  final VoidCallback onSend, onRetry, onLatest, onInformation;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: businessAppBar(
      context,
      AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Trợ lý AI'),
            Text(
              associationName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Thông tin & hạn mức',
            onPressed: onInformation,
            icon: const Icon(Icons.info_outline_rounded),
          ),
        ],
      ),
    ),
    body: Column(
      children: [
        if (MediaQuery.viewInsetsOf(context).bottom == 0) AssistantDocumentControl(state: state),
        _ConversationPane(
          associationName: associationName,
          state: state,
          scroll: scroll,
          onRetry: onRetry,
          showLatest: showLatest,
          onPick: onPick,
          onLatest: onLatest,
        ),
        _ComposerPanel(
          controller: controller,
          state: state,
          focus: focus,
          onSend: onSend,
          onInformation: onInformation,
        ),
      ],
    ),
  );
}

class _ConversationPane extends StatelessWidget {
  const _ConversationPane({
    required this.associationName,
    required this.state,
    required this.scroll,
    required this.onRetry,
    required this.showLatest,
    required this.onPick,
    required this.onLatest,
  });
  final String associationName;
  final AssistantState state;
  final ScrollController scroll;
  final bool showLatest;
  final VoidCallback onRetry, onLatest;
  final ValueChanged<String> onPick;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Stack(
      children: [
        if (state.messages.isEmpty &&
            state.failure == null &&
            state.policyFailure == null &&
            state.allowanceFailure == null &&
            state.allowance?.included == true &&
            (state.allowance?.remaining ?? 0) > 0 &&
            !state.checkingAccess)
          AssistantWelcome(
            associationName: associationName,
            allowance: state.allowance,
            onPick: onPick,
          )
        else
          AssistantChatList(scroll: scroll, state: state, onRetry: onRetry),
        if (showLatest)
          Positioned(
            right: AppSpacing.s4,
            bottom: AppSpacing.s4,
            child: FloatingActionButton.small(
              heroTag: null,
              tooltip: 'Xuống cuối cuộc trò chuyện',
              onPressed: onLatest,
              child: const Icon(Icons.arrow_downward),
            ),
          ),
      ],
    ),
  );
}

class _ComposerPanel extends StatelessWidget {
  const _ComposerPanel({
    required this.controller,
    required this.state,
    required this.focus,
    required this.onSend,
    required this.onInformation,
  });
  final TextEditingController controller;
  final AssistantState state;
  final FocusNode focus;
  final VoidCallback onSend, onInformation;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border(top: BorderSide(color: AppColors.border)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AssistantChatActions(
              controller: controller,
              state: state,
              focusNode: focus,
              onSend: onSend,
            ),
            if (MediaQuery.viewInsetsOf(context).bottom == 0)
              TextButton(
                onPressed: onInformation,
                style: TextButton.styleFrom(
                  textStyle: AppTypography.caption,
                  minimumSize: const Size(AppSpacing.minTouchTarget, AppSpacing.minTouchTarget),
                ),
                child: const Text('AI có thể sai · Thông tin & hạn mức'),
              ),
          ],
        ),
      ),
    ),
  );
}
