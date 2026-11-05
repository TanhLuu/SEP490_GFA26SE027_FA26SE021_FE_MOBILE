import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/widgets/inline_alert.dart';
import '../../../core/widgets/ai_markdown.dart';
import '../../community/presentation/widgets/community_widgets.dart';
import '../../networking/data/networking_repository.dart';
import '../../networking/presentation/networking_routes.dart';
import '../data/assistant_repository.dart';
import 'assistant_cubit.dart';
import '../../../app/router/business_shell.dart';

class AssistantPage extends StatelessWidget {
  const AssistantPage({super.key});
  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Trợ lý AI',
    child: (context, association) {
      final identity = context.read<NetworkingIdentity>();
      return BlocProvider(
        key: ValueKey('${identity.companyId}:${association.tenantId}'),
        create: (_) => AssistantCubit(
          AssistantRepository(context.read<NetworkingRepository>().api),
          identity.companyId,
          association.tenantId,
        )..loadPolicy(),
        child: AssistantChatView(associationName: association.name),
      );
    },
  );
}

/// Conversation surface; the feature Cubit owns requests, quotas and history.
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
      value: context.read<AssistantCubit>(),
      child: BlocBuilder<AssistantCubit, AssistantState>(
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
                    onPressed: context.read<AssistantCubit>().loadPolicy,
                    child: const Text('Tải lại thông báo của trợ lý'),
                  ),
                if (state.messages.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.s4),
                  OutlinedButton.icon(
                    onPressed: state.busy
                        ? null
                        : () {
                            final assistant = context.read<AssistantCubit>();
                            Navigator.of(context).pop();
                            assistant.reset();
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
  Widget build(BuildContext context) => BlocConsumer<AssistantCubit, AssistantState>(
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
      appBar: businessAppBar(context, AppBar(title: const Text('Trợ lý AI'))),
      body: Column(
        children: [
          Expanded(
            child:
                state.messages.isEmpty &&
                    state.pendingQuestion == null &&
                    state.failure == null &&
                    state.policyFailure == null
                ? Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Tôi có thể giúp gì?',
                            style: AppTypography.titleLarge,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Hỏi về hiệp hội và quyền lợi của bạn.',
                            style: AppTypography.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView(
                    controller: scroll,
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      if (state.policyFailure != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            children: [
                              const Expanded(child: Text('Chưa tải được thông tin trợ lý.')),
                              TextButton(
                                onPressed: context.read<AssistantCubit>().loadPolicy,
                                child: const Text('Thử lại'),
                              ),
                            ],
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: [
                            if (state.failure != null)
                              InlineAlert(
                                tone: AlertTone.warning,
                                message: state.failure?.code == 'AI_OUTPUT_TRUNCATED'
                                    ? 'AI chưa trả lời trọn vẹn trong giới hạn hiện tại. Hãy chia câu hỏi thành từng ý hoặc yêu cầu tóm tắt ngắn hơn. Nội dung đã nhập được giữ nguyên.'
                                    : state.failure?.code == 'AI_QUESTION_TOO_LONG'
                                    ? 'Câu hỏi tối đa ${state.allowance?.maximumChars} ký tự, vui lòng viết ngắn hơn.'
                                    : state.failure?.code == 'MEMBERSHIP_BENEFIT_LIMIT_REACHED'
                                    ? 'Bạn đã dùng hết lượt hỏi AI trong tháng này.'
                                    : state.failure?.code == 'AI_BUSY'
                                    ? 'Hệ thống AI đang bận, vui lòng thử lại sau.'
                                    : state.failure?.code == 'AI_RATE_LIMITED'
                                    ? 'Thao tác quá nhanh, vui lòng thử lại sau ít phút.'
                                    : 'Chưa thể trả lời. Kiểm tra quyền AI, hạn mức gói và dữ liệu hiệp hội. Nội dung đã nhập được giữ nguyên.',
                              ),
                          ],
                        ),
                      ),
                      for (final message in state.messages) AssistantMessageCard(message: message),
                      if (state.pendingQuestion case final question?) ...[
                        AssistantMessageCard(message: AssistantMessage('Bạn', question)),
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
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
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight:
                                  ((MediaQuery.sizeOf(context).height -
                                              MediaQuery.viewInsetsOf(context).bottom) *
                                          .3)
                                      .clamp(80, 160),
                            ),
                            child: TextField(
                              key: const ValueKey('assistant-composer'),
                              controller: controller,
                              enabled: !state.busy,
                              maxLength: state.allowance?.maximumChars,
                              maxLengthEnforcement: MaxLengthEnforcement.none,
                              minLines: 1,
                              maxLines: 5,
                              textCapitalization: TextCapitalization.sentences,
                              keyboardType: TextInputType.multiline,
                              decoration: InputDecoration(
                                hintText: 'Nhắn tin cho trợ lý…',
                                counterText: '',
                                errorText:
                                    state.allowance != null &&
                                        controller.text.length > state.allowance!.maximumChars
                                    ? 'Tối đa ${state.allowance!.maximumChars} ký tự.'
                                    : null,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: IconButton.filled(
                            key: const ValueKey('assistant-send'),
                            tooltip: 'Gửi câu hỏi',
                            onPressed:
                                state.busy ||
                                    state.allowance == null ||
                                    state.policyFailure != null ||
                                    !state.allowance!.included ||
                                    state.allowance!.remaining == 0 ||
                                    controller.text.trim().isEmpty ||
                                    controller.text.length > state.allowance!.maximumChars
                                ? null
                                : () => context.read<AssistantCubit>().send(controller.text),
                            icon: state.busy
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.arrow_upward, size: 22),
                          ),
                        ),
                      ],
                    ),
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

class AssistantMessageCard extends StatelessWidget {
  const AssistantMessageCard({super.key, required this.message});
  final AssistantMessage message;
  @override
  Widget build(BuildContext context) {
    final mine = message.role == 'Bạn';
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * (mine ? .84 : 1)),
        margin: const EdgeInsets.only(bottom: 20),
        padding: EdgeInsets.all(mine ? 14 : 4),
        decoration: BoxDecoration(
          color: mine ? AppColors.primarySubtle : Colors.transparent,
          borderRadius: AppRadius.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!mine) ...[
              Text(message.role, style: AppTypography.eyebrow),
              const SizedBox(height: 8),
            ],
            if (mine)
              SelectableText(message.text, style: AppTypography.bodyLarge)
            else
              AiMarkdown(data: message.text),
            if (message.citations.isNotEmpty || message.disclaimer.isNotEmpty)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text('Nguồn & lưu ý', style: AppTypography.caption),
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final citation in message.citations)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.s1),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('• '),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (citation.title != null && citation.title!.isNotEmpty)
                                      Text(
                                        citation.title!,
                                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    if (citation.excerpt.isNotEmpty)
                                      Text(
                                        citation.excerpt,
                                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (message.disclaimer.isNotEmpty)
                        Text(message.disclaimer, style: AppTypography.caption),
                    ],
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
