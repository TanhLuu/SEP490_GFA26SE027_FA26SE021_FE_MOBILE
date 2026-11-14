import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/app_ui.dart';

import '../../domain/community_models.dart';
import '../bloc/community_cubits.dart';

import 'community_question_card_content.dart';

class CommunityQuestionCard extends StatelessWidget {
  const CommunityQuestionCard({
    super.key,
    required this.index,
    required this.question,
    required this.state,
  });
  final int index;
  final SurveyQuestion question;
  final SurveyFormState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SurveyFormCubit>();
    final draft = state.answers[question.questionId] ?? const AnswerDraft();
    final error = state.errors[question.questionId];
    final Widget input = switch (question.type) {
      SurveyQuestionType.text => TextFormField(
        initialValue: draft.text,
        minLines: 3,
        maxLines: 6,
        maxLength: 10000,
        decoration: InputDecoration(labelText: 'Câu trả lời', errorText: error),
        onChanged: (value) => cubit.setText(question.questionId, value),
      ),
      SurveyQuestionType.number => TextFormField(
        initialValue: draft.number,
        keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
        decoration: InputDecoration(labelText: 'Nhập số', errorText: error),
        onChanged: (value) => cubit.setNumber(question.questionId, value),
      ),
      SurveyQuestionType.rating => Wrap(
        spacing: AppSpacing.s2,
        children: [
          for (final score in ratingScale)
            ChoiceChip(
              label: Text('$score'),
              selected: draft.number == '$score',
              onSelected: (_) => cubit.setNumber(question.questionId, '$score'),
            ),
        ],
      ),
      SurveyQuestionType.singleChoice => _CommunityQuestionCardContent(
        draft: draft,
        cubit: cubit,
        question: question,
      ),
      SurveyQuestionType.multipleChoice => Column(
        children: [
          for (final option in question.options)
            ChoiceFrame(
              selected: draft.optionIds.contains(option.optionId),
              child: CheckboxListTile(
                value: draft.optionIds.contains(option.optionId),
                minTileHeight: 58,
                title: Text(
                  option.optionText,
                  style: AppTypography.bodyLarge.copyWith(
                    fontSize: 17,
                    fontWeight: draft.optionIds.contains(option.optionId)
                        ? FontWeight.w600
                        : FontWeight.w400,
                  ),
                ),
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: (checked) =>
                    cubit.toggleMultiple(question.questionId, option.optionId, checked ?? false),
              ),
            ),
        ],
      ),
    };
    final hint = [
      switch (question.type) {
        SurveyQuestionType.multipleChoice => 'Có thể chọn nhiều phương án.',
        SurveyQuestionType.singleChoice => 'Chọn một phương án.',
        SurveyQuestionType.rating => 'Thang điểm 1 (thấp) – 5 (cao).',
        _ => '',
      },
      question.isRequired ? 'Bắt buộc trả lời.' : 'Không bắt buộc.',
    ].where((part) => part.isNotEmpty).join(' ');
    final showsOwnError =
        question.type == SurveyQuestionType.text || question.type == SurveyQuestionType.number;
    return CommunityQuestionCardContent(
      question: question,
      hint: hint,
      input: input,
      error: error,
      showsOwnError: showsOwnError,
    );
  }
}

class _CommunityQuestionCardContent extends StatelessWidget {
  const _CommunityQuestionCardContent({
    required this.draft,
    required this.cubit,
    required this.question,
  });

  final AnswerDraft draft;
  final SurveyFormCubit cubit;
  final SurveyQuestion question;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final draft = this.draft;
    final cubit = this.cubit;
    final question = this.question;
    return RadioGroup<String>(
      groupValue: draft.optionIds.isEmpty ? null : draft.optionIds.first,
      onChanged: (value) => value == null ? null : cubit.selectSingle(question.questionId, value),
      child: Column(
        children: [
          for (final option in question.options)
            ChoiceFrame(
              selected: draft.optionIds.contains(option.optionId),
              child: RadioListTile<String>(
                value: option.optionId,
                minTileHeight: 58,
                title: Text(
                  option.optionText,
                  style: AppTypography.bodyLarge.copyWith(
                    fontSize: 17,
                    fontWeight: draft.optionIds.contains(option.optionId)
                        ? FontWeight.w600
                        : FontWeight.w400,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
