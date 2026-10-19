import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/widgets/inline_alert.dart';
import '../../../core/network/json_readers.dart';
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
        child: const _Chat(),
      );
    },
  );
}

class _Chat extends StatefulWidget {
  const _Chat();
  @override
  State<_Chat> createState() => _ChatState();
}

class _ChatState extends State<_Chat> {
  final controller = TextEditingController();
  @override
  void dispose() {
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
              onPressed: state.busy ? null : context.read<AssistantCubit>().reset,
              icon: const Icon(Icons.add_comment_outlined),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          if (state.disclaimer.isNotEmpty) Text(state.disclaimer),
          if (state.policyFailure != null)
            TextButton(
              onPressed: context.read<AssistantCubit>().loadPolicy,
              child: const Text('Tải lại thông báo của trợ lý'),
            ),
          if (state.failure != null)
            const InlineAlert(
              tone: AlertTone.warning,
              message:
                  'Chưa thể trả lời. Kiểm tra quyền AI, hạn mức gói và dữ liệu hiệp hội. Nội dung đã nhập được giữ nguyên.',
            ),
          for (final message in state.messages) AssistantMessageCard(message: message),
          if (state.pendingQuestion case final question?) ...[
            AssistantMessageCard(message: AssistantMessage('Bạn', question)),
            AssistantMessageCard(
              message: AssistantMessage(
                'Trợ lý AI',
                state.pendingText.isEmpty ? 'Đang soạn câu trả lời…' : state.pendingText,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.s3),
          TextField(
            controller: controller,
            enabled: !state.busy,
            maxLength: 8000,
            minLines: 2,
            maxLines: 6,
            decoration: const InputDecoration(labelText: 'Câu hỏi', border: OutlineInputBorder()),
          ),
          FilledButton(
            onPressed: state.busy
                ? null
                : () => context.read<AssistantCubit>().send(controller.text),
            child: Text(state.busy ? 'Đang trả lời…' : 'Gửi câu hỏi'),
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
          SelectableText(message.text),
          for (var index = 0; index < message.citations.length; index++)
            TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (context) => SafeArea(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.screen),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          textOf(message.citations[index], 'title'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        SelectableText(textOf(message.citations[index], 'excerpt')),
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Đóng'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              child: Text('[${index + 1}] ${textOf(message.citations[index], 'title')}'),
            ),
          if (message.disclaimer.isNotEmpty)
            Text(message.disclaimer, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    ),
  );
}
