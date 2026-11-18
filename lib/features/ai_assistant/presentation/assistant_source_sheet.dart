import 'package:flutter/material.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../domain/assistant_models.dart';

class AssistantSourceSheet extends StatelessWidget {
  const AssistantSourceSheet({super.key, required this.groups});
  final List<AssistantSourceGroup> groups;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height * .75,
      child: ListView(
        key: const ValueKey('assistant-source-list'),
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          Text('Tài liệu tham khảo', style: AppTypography.titleMedium),
          const SizedBox(height: AppSpacing.s2),
          const Text('Các đoạn nguồn dùng cho câu trả lời này. Hãy đối chiếu khi cần xác nhận.'),
          const SizedBox(height: AppSpacing.s4),
          for (final group in groups)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText(group.title, style: AppTypography.bodySemiBold),
                  if (group.version.isNotEmpty)
                    Text('Phiên bản ${group.version}', style: AppTypography.caption),
                  const SizedBox(height: AppSpacing.s2),
                  if (group.excerpts.isNotEmpty)
                    for (final excerpt in group.excerpts)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.s3),
                        child: SelectableText(excerpt, style: AppTypography.bodyMedium),
                      )
                  else
                    const Text('Nguồn này không có đoạn trích để hiển thị.'),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
