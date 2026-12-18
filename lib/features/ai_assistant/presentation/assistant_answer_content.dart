import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/ai_markdown.dart';
import '../domain/assistant_models.dart';
import 'assistant_sources_tile.dart';

class AssistantAnswerContent extends StatelessWidget {
  const AssistantAnswerContent({super.key, required this.message});
  final AssistantMessage message;
  @override
  Widget build(BuildContext context) {
    final paragraphs = message.text.split('\n\n');
    final hasParagraphSources =
        !message.noEvidence &&
        message.citations.isNotEmpty &&
        (paragraphs.length == 1 || AssistantSourceGroup.from(message.citations).length > 1) &&
        message.citations.every((citation) => citation.supports.any(paragraphs.contains));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.auto_awesome_rounded, size: AppSpacing.s4, color: AppColors.primary),
            const SizedBox(width: AppSpacing.s2),
            Text(message.label, style: AppTypography.eyebrow.copyWith(color: AppColors.primary)),
          ],
        ),
        const SizedBox(height: AppSpacing.s2),
        if (hasParagraphSources)
          for (final paragraph in paragraphs) ...[
            AiMarkdown(data: paragraph),
            AssistantSourcesTile(message: message, paragraph: paragraph),
          ]
        else
          AiMarkdown(data: message.text),
        if (message.readCoverage case final coverage?)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
            child: Text(
              'Đã đọc ${coverage.documentsRead}/${coverage.documentsSelected} tài liệu · ${coverage.chunksRead} đoạn'
              '${coverage.partial ? ' · Chưa bao quát toàn bộ' : ''}',
              style: AppTypography.caption,
            ),
          ),
        if (!hasParagraphSources && !message.noEvidence && message.citations.isNotEmpty)
          AssistantSourcesTile(message: message),
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(
            tooltip: 'Sao chép câu trả lời',
            icon: const Icon(Icons.copy_outlined),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: message.text));
              if (context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Đã sao chép câu trả lời.')));
              }
            },
          ),
        ),
      ],
    );
  }
}
