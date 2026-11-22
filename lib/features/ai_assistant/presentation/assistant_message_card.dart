import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_typography.dart';

import 'assistant_answer_content.dart';

import 'bloc/assistant_bloc.dart';

class AssistantMessageCard extends StatelessWidget {
  const AssistantMessageCard({super.key, required this.message});
  final AssistantMessage message;
  @override
  Widget build(BuildContext context) {
    final mine = message.isUser;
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
            if (mine)
              SelectableText(
                message.text,
                style: AppTypography.bodyLarge.copyWith(color: AppColors.onPrimary),
              )
            else
              AssistantAnswerContent(message: message),
          ],
        ),
      ),
    );
  }
}
