import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_colors.dart';

import '../../../app/theme/app_typography.dart';

import 'bloc/assistant_bloc.dart';
import '../../../app/router/business_shell.dart';
import 'assistant_welcome.dart';
import 'assistant_chat_list.dart';
import 'assistant_chat_actions.dart';

/// Conversation surface; the feature Bloc owns requests, quotas and history.
class AssistantChatView extends StatefulWidget {
  const AssistantChatView({super.key, required this.associationName});
  final String associationName;
  @override
  State<AssistantChatView> createState() => _ChatState();
}

class _ChatState extends State<AssistantChatView> {
  final controller = TextEditingController();
  final scroll = ScrollController();
  int observedCompleted = 0;
  @override
  void initState() {
    super.initState();
    controller.addListener(_inputChanged);
  }

  void _inputChanged() {
    if (mounted) setState(() {});
  }

  void _revealLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scroll.hasClients) {
        scroll.animateTo(
          scroll.position.maxScrollExtent,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    controller.removeListener(_inputChanged);
    controller.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> _information() => showModalBottomSheet<void>(
    isScrollControlled: true,
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => BlocProvider.value(
      value: context.read<AssistantBloc>(),
      child: BlocBuilder<AssistantBloc, AssistantState>(
        builder: (context, state) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Thông tin trợ lý', style: AppTypography.titleMedium),
                const SizedBox(height: 16),
                Text(widget.associationName, style: AppTypography.bodySemiBold),
                const SizedBox(height: 8),
                const Text('Trả lời từ tài liệu của hiệp hội và thông tin hội viên của bạn.'),
                if (state.allowance case final allowance?) ...[
                  const SizedBox(height: 16),
                  Text('Còn ${allowance.remaining}/${allowance.limit} lượt hỏi tháng này'),
                ],
                if (state.disclaimer.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(state.disclaimer, style: AppTypography.bodyMedium),
                ],
                if (state.policyFailure != null)
                  TextButton(
                    onPressed: () =>
                        context.read<AssistantBloc>().add(AssistantLoadPolicyRequested()),
                    child: const Text('Tải lại thông báo của trợ lý'),
                  ),
                if (state.messages.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.s4),
                  OutlinedButton.icon(
                    onPressed: state.busy
                        ? null
                        : () {
                            final assistant = context.read<AssistantBloc>();
                            Navigator.of(context).pop();
                            assistant.add(const AssistantResetRequested());
                          },
                    icon: const Icon(Icons.add_comment_outlined),
                    label: const Text('Cuộc trò chuyện mới'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => BlocConsumer<AssistantBloc, AssistantState>(
    listenWhen: (old, next) =>
        next.completed != old.completed || next.pendingQuestion != old.pendingQuestion,
    listener: (_, state) {
      if (state.completed != observedCompleted) {
        observedCompleted = state.completed;
        controller.clear();
      }
      _revealLatest();
    },
    builder: (context, state) => Scaffold(
      appBar: businessAppBar(
        context,
        AppBar(
          title: const Text('Trợ lý AI'),
          actions: [
            IconButton(
              tooltip: 'Thông tin & hạn mức',
              onPressed: _information,
              icon: const Icon(Icons.info_outline_rounded),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child:
                state.messages.isEmpty &&
                    state.pendingQuestion == null &&
                    state.failure == null &&
                    state.policyFailure == null
                ? AssistantWelcome(
                    associationName: widget.associationName,
                    allowance: state.allowance,
                    onPick: (question) {
                      controller
                        ..text = question
                        ..selection = TextSelection.collapsed(offset: question.length);
                    },
                  )
                : AssistantChatList(scroll: scroll, state: state),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AssistantChatActions(controller: controller, state: state),
                    if (MediaQuery.viewInsetsOf(context).bottom == 0)
                      TextButton(
                        onPressed: _information,
                        style: TextButton.styleFrom(
                          textStyle: AppTypography.caption,
                          minimumSize: const Size(48, 48),
                          foregroundColor: AppColors.textMuted,
                        ),
                        child: const Text('AI có thể sai · Thông tin & hạn mức'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
