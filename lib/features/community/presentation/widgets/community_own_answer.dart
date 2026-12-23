import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/vietnam_number.dart';

import '../../domain/community_models.dart';

/// One question with the company's answer: choices with the picked ones ticked, or the text or
/// number given; "Không trả lời" when it was left out.
class CommunityOwnAnswer extends StatelessWidget {
  const CommunityOwnAnswer({
    super.key,
    required this.index,
    required this.question,
    required this.answer,
    required this.last,
  });
  final int index;
  final SurveyQuestion question;
  final SurveyOwnAnswer? answer;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final answer = this.answer;
    final choices =
        question.type == SurveyQuestionType.singleChoice ||
        question.type == SurveyQuestionType.multipleChoice;
    final value = question.type == SurveyQuestionType.text
        ? answer?.text
        : answer?.number == null
        ? null
        : question.type == SurveyQuestionType.rating
        ? '${formatVietnamNumber(answer!.number!)} / 5'
        : formatVietnamNumber(answer!.number!);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${index + 1}. ${question.questionText}',
              style: AppTypography.bodyLarge.copyWith(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            if (choices)
              for (final option in question.options)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Icon(
                        answer?.optionIds.contains(option.optionId) == true
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 20,
                        color: answer?.optionIds.contains(option.optionId) == true
                            ? AppColors.textPrimary
                            : AppColors.borderStrong,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          option.optionText,
                          style: answer?.optionIds.contains(option.optionId) == true
                              ? AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w600)
                              : AppTypography.bodyLarge.copyWith(color: AppColors.textMuted),
                        ),
                      ),
                    ],
                  ),
                )
            else
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: const BorderRadius.all(Radius.circular(12)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    value == null || value.isEmpty ? 'Không trả lời' : value,
                    style: value == null || value.isEmpty
                        ? AppTypography.bodyMedium.copyWith(color: AppColors.textMuted)
                        : AppTypography.bodyLarge,
                  ),
                ),
              ),
            if (choices && (answer == null || answer.optionIds.isEmpty))
              Text(
                'Không trả lời',
                style: AppTypography.caption.copyWith(color: AppColors.textMuted),
              ),
          ],
        ),
      ),
    );
  }
}
