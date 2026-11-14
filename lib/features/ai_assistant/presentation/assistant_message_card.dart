import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_typography.dart';

import '../../../core/widgets/ai_markdown.dart';

import 'bloc/assistant_cubit.dart';

import 'assistant_message_card_content.dart';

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
          color: mine ? AppColors.primary : Colors.transparent,
          borderRadius: mine
              ? const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(6),
                )
              : AppRadius.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!mine) ...[
              Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, size: 16, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Text(
                    message.role,
                    style: AppTypography.eyebrow.copyWith(color: AppColors.primary),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            if (mine)
              SelectableText(
                message.text,
                style: AppTypography.bodyLarge.copyWith(color: AppColors.onPrimary),
              )
            else
              AiMarkdown(data: message.text),
            if (message.citations.isNotEmpty || message.disclaimer.isNotEmpty)
              AssistantMessageCardContent(message: message),
          ],
        ),
      ),
    );
  }
}
