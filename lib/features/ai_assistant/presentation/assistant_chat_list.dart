import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/widgets/inline_alert.dart';

import 'bloc/assistant_cubit.dart';

import 'assistant_message_card.dart';

class AssistantChatList extends StatelessWidget {
  const AssistantChatList({super.key, required this.scroll, required this.state});

  final ScrollController scroll;

  final AssistantState state;

  @override
  Widget build(BuildContext context) {
    final scroll = this.scroll;
    final state = this.state;
    return ListView(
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
    );
  }
}
