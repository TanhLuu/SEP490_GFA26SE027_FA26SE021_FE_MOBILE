import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/widgets/inline_alert.dart';
import 'bloc/assistant_bloc.dart';
import 'assistant_failure_message.dart';

class AssistantAccessNotice extends StatelessWidget {
  const AssistantAccessNotice({super.key, required this.state});
  final AssistantState state;
  @override
  Widget build(BuildContext context) {
    final allowance = state.allowance;
    final text = state.checkingAccess
        ? 'Đang kiểm tra quyền dùng trợ lý…'
        : state.allowanceFailure != null
        ? 'Chưa kiểm tra được quyền dùng AI.'
        : state.policyFailure != null
        ? 'Chưa tải được thông báo của trợ lý.'
        : allowance == null
        ? 'Chưa có thông tin quyền dùng AI.'
        : !allowance.included
        ? 'Gói hội viên hiện tại chưa bao gồm trợ lý AI.'
        : allowance.remaining == 0
        ? 'Bạn đã dùng hết lượt hỏi AI trong tháng này.'
        : null;
    if (text == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s3),
      child: Column(
        children: [
          Text(text),
          if (!state.checkingAccess)
            TextButton(
              onPressed: () => context.read<AssistantBloc>().add(AssistantLoadPolicyRequested()),
              child: const Text('Kiểm tra lại quyền'),
            ),
        ],
      ),
    );
  }
}

class AssistantFailureNotice extends StatelessWidget {
  const AssistantFailureNotice({super.key, required this.state, this.onRetry});
  final AssistantState state;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) {
    final error = state.failure;
    if (error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InlineAlert(
            tone: AlertTone.warning,
            message: assistantFailureMessage(error, state.allowance?.maximumChars),
          ),
          if (state.retryText != null && assistantCanRetry(error))
            TextButton.icon(
              onPressed: state.canSend(state.retryText!) ? onRetry : null,
              icon: const Icon(Icons.refresh),
              label: Text(state.uncertain ? 'Kiểm tra lại câu hỏi' : 'Thử lại câu hỏi'),
            ),
        ],
      ),
    );
  }
}

class AssistantWaiting extends StatelessWidget {
  const AssistantWaiting({super.key, this.progress});
  final AssistantReadingProgress? progress;
  String get label => switch (progress?.stage) {
    AssistantReadStage.searching => 'Đang tìm tài liệu…',
    AssistantReadStage.reading => 'Đang đọc tài liệu (${progress!.completed}/${progress!.total})…',
    AssistantReadStage.synthesizing => 'Đang tổng hợp câu trả lời…',
    null => 'Đang trả lời',
  };
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.s4),
    child: Semantics(
      liveRegion: true,
      label: label,
      child: Row(
        children: [
          const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: AppSpacing.s3),
          Flexible(child: Text(label)),
        ],
      ),
    ),
  );
}
