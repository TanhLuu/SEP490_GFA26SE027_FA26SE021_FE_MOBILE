import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';

import '../../../app/theme/app_typography.dart';
import '../../../core/widgets/d_list.dart';

import '../domain/assistant_models.dart';

/// Design D: what the assistant knows, how many questions are left, and questions to start from.
class AssistantWelcome extends StatelessWidget {
  const AssistantWelcome({
    super.key,
    required this.allowance,
    required this.onPick,
    required this.documentCount,
  });
  final AssistantAllowance? allowance;
  final ValueChanged<String> onPick;
  final int documentCount;

  List<String> get _suggestions => [
    documentCount > 1
        ? 'Tóm tắt nội dung chính của tất cả tài liệu đã chọn.'
        : 'Tóm tắt nội dung chính của tài liệu giúp tôi.',
    documentCount > 1 ? 'Summarize all selected documents.' : 'Summarize the selected document.',
    if (documentCount > 1)
      'So sánh nội dung của các tài liệu đã chọn. Nếu khác chủ đề, hãy nói rõ.',
  ];

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
    children: [
      Container(
        width: 52,
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: AppColors.primarySubtle, shape: BoxShape.circle),
        child: Icon(Icons.auto_awesome_rounded, color: AppColors.primary, size: 26),
      ),
      const SizedBox(height: 16),
      Text(
        'Tôi có thể giúp gì?',
        style: AppTypography.brandTitle.copyWith(fontSize: 28, height: 34 / 28, letterSpacing: -.6),
      ),
      const SizedBox(height: 6),
      Text(
        'Tra cứu, giải thích, tóm tắt và so sánh tài liệu được cấp quyền, kèm nguồn tham khảo. Hỗ trợ tiếng Việt và tiếng Anh.',
        style: AppTypography.bodyMedium.copyWith(fontSize: 15),
      ),
      if (allowance case final allowance? when allowance.included) ...[
        const SizedBox(height: 10),
        Text(
          'Còn ${allowance.remaining}/${allowance.limit} lượt hỏi trong tháng',
          style: AppTypography.bodySemiBold.copyWith(
            fontSize: 14,
            color: allowance.remaining == 0 ? AppColors.danger : AppColors.primary,
          ),
        ),
      ],
      const DHeading('Gợi ý câu hỏi'),
      for (final (index, question) in _suggestions.indexed)
        DListRow(
          leading: Icon(Icons.chat_bubble_outline_rounded, size: 20, color: AppColors.primary),
          title: question,
          titleLines: 2,
          trailing: Icon(Icons.north_west_rounded, size: 18, color: AppColors.textMuted),
          last: index == _suggestions.length - 1,
          onTap: () => onPick(question),
        ),
    ],
  );
}
