import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../app/theme/app_spacing.dart';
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
        child: _Chat(associationName: association.name),
      );
    },
  );
}

class _Chat extends StatefulWidget {
  const _Chat({required this.associationName});
  final String associationName;
  @override
  State<_Chat> createState() => _ChatState();
}

class _ChatState extends State<_Chat> {
  final controller = TextEditingController();
  @override
  void initState() {
    super.initState();
    controller.addListener(_inputChanged);
  }

  void _inputChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    controller.removeListener(_inputChanged);
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<AssistantCubit, AssistantState>(
    listenWhen: (old, next) => next.completed != old.completed,
    listener: (_, _) => controller.clear(),
    builder: (context, state) => Scaffold(
      appBar: businessAppBar(
        context,
        AppBar(
          title: const Text('Trợ lý AI'),
          actions: [
            IconButton(
              tooltip: 'Cuộc trò chuyện mới',
              onPressed:
                  state.busy ||
                      state.allowance == null ||
                      state.policyFailure != null ||
                      !state.allowance!.included ||
                      state.allowance!.remaining == 0 ||
                      controller.text.trim().isEmpty ||
                      controller.text.length > state.allowance!.maximumChars
                  ? null
                  : context.read<AssistantCubit>().reset,
              icon: const Icon(Icons.add_comment_outlined),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          Text(
            'Đang hỏi về ${widget.associationName}',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: AppSpacing.s2),
          const Text(
            'Giải đáp từ tài liệu của hiệp hội đang chọn; kiểm tra gói và thời hạn hội viên của bạn.',
          ),
          const SizedBox(height: AppSpacing.s3),
          if (state.messages.isEmpty)
            const Text(
              'Bạn có thể hỏi tiếp “chi tiết”, “bao nhiêu?” hoặc “đến khi nào?” về nội dung vừa trao đổi.',
            ),
          if (state.disclaimer.isNotEmpty) Text(state.disclaimer),
          if (state.policyFailure != null)
            TextButton(
              onPressed: context.read<AssistantCubit>().loadPolicy,
              child: const Text('Tải lại thông báo của trợ lý'),
            ),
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
          for (final message in state.messages) AssistantMessageCard(message: message),
          if (state.pendingQuestion case final question?) ...[
            AssistantMessageCard(message: AssistantMessage('Bạn', question)),
            const AssistantMessageCard(message: AssistantMessage('Trợ lý AI', 'Đang trả lời')),
          ],
          const SizedBox(height: AppSpacing.s3),
          if (state.allowance case final allowance?)
            Text('Còn ${allowance.remaining}/${allowance.limit} lượt hỏi tháng này'),
          TextField(
            controller: controller,
            enabled: !state.busy,
            maxLength: state.allowance?.maximumChars,
            maxLengthEnforcement: MaxLengthEnforcement.none,
            minLines: 2,
            maxLines: 6,
            decoration: InputDecoration(
              errorText:
                  state.allowance != null && controller.text.length > state.allowance!.maximumChars
                  ? 'Câu hỏi tối đa ${state.allowance!.maximumChars} ký tự, vui lòng viết ngắn hơn.'
                  : null,
              labelText: 'Câu hỏi',
              hintText: 'Hỏi về tài liệu, gói hoặc thời hạn hội viên…',
              border: const OutlineInputBorder(),
            ),
          ),
          FilledButton(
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
            child: Text(state.busy ? 'Đang trả lời' : 'Gửi câu hỏi'),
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
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message.role, style: const TextStyle(fontWeight: FontWeight.bold)),
          if (message.role == 'Trợ lý AI')
            AiMarkdown(data: message.text)
          else
            SelectableText(message.text),
          if (message.citations.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s2),
            Text(
              'Nguồn:',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppSpacing.s1),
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
                              style: Theme.of(
                                context,
                              ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          if (citation.excerpt.isNotEmpty)
                            Text(
                              citation.excerpt,
                              style: Theme.of(
                                context,
                              ).textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (message.disclaimer.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s2),
              child: Text(message.disclaimer, style: Theme.of(context).textTheme.bodySmall),
            ),
        ],
      ),
    ),
  );
}
