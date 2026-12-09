import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import 'bloc/assistant_bloc.dart';
import 'assistant_failure_message.dart';

class AssistantInformationSheet extends StatelessWidget {
  const AssistantInformationSheet({super.key, required this.associationName});
  final String associationName;
  @override
  Widget build(BuildContext context) => BlocBuilder<AssistantBloc, AssistantState>(
    builder: (context, state) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Thông tin trợ lý', style: AppTypography.titleMedium),
            const SizedBox(height: AppSpacing.s4),
            Text(associationName, style: AppTypography.bodySemiBold),
            const SizedBox(height: AppSpacing.s2),
            const Text(
              'Trợ lý đọc tài liệu được cấp quyền và giữ trích đoạn nguồn nguyên văn. Hãy đặt câu hỏi bằng tiếng Việt. Tên riêng và thuật ngữ tiếng Anh được giữ trong phần trả lời bằng tiếng Việt. Trợ lý cung cấp thông tin từ tài liệu của hiệp hội.',
            ),
            _AllowanceDetails(state: state),
            if (state.disclaimer.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.s3),
              Text(state.disclaimer, style: AppTypography.bodyMedium),
            ],
            const SizedBox(height: AppSpacing.s3),
            const Text(
              'Đổi hiệp hội sẽ bắt đầu cuộc trò chuyện mới. Hãy đối chiếu nguồn khi cần xác nhận.',
            ),
            if (state.messages.isNotEmpty)
              OutlinedButton.icon(
                onPressed: state.busy
                    ? null
                    : () {
                        final bloc = context.read<AssistantBloc>();
                        Navigator.of(context).pop();
                        bloc.add(const AssistantResetRequested());
                      },
                icon: const Icon(Icons.add_comment_outlined),
                label: const Text('Cuộc trò chuyện mới'),
              ),
          ],
        ),
      ),
    ),
  );
}

class _AllowanceDetails extends StatelessWidget {
  const _AllowanceDetails({required this.state});
  final AssistantState state;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (state.allowance case final allowance? when state.allowanceFailure == null) ...[
        const SizedBox(height: AppSpacing.s4),
        Text(
          allowance.included
              ? 'Còn ${allowance.remaining}/${allowance.limit} lượt hỏi tháng này'
              : 'Gói hội viên chưa bao gồm trợ lý AI.',
        ),
      ],
      TextButton.icon(
        onPressed: state.checkingAccess
            ? null
            : () => context.read<AssistantBloc>().add(AssistantLoadPolicyRequested()),
        icon: const Icon(Icons.refresh),
        label: Text(state.checkingAccess ? 'Đang kiểm tra quyền…' : 'Kiểm tra lại quyền'),
      ),
      if (state.policyFailure != null) const Text('Chưa tải được thông báo của trợ lý.'),
      if (state.allowanceFailure case final error?) Text(assistantAccessFailureMessage(error)),
    ],
  );
}
