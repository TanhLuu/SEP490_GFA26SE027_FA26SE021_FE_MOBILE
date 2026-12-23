import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../core/utils/vietnam_number.dart';
import '../../../../core/widgets/app_ui.dart';

import '../../domain/community_models.dart';
import '../bloc/community_blocs.dart';

import 'question_frame.dart';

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
    final bloc = context.read<SurveyFormBloc>();
    final draft = state.answers[question.questionId] ?? const AnswerDraft();
    final error = state.errors[question.questionId];
    final Widget input = switch (question.type) {
      SurveyQuestionType.text => TextFormField(
        initialValue: draft.text,
        minLines: 3,
        maxLines: 6,
        maxLength: 10000,
        decoration: InputDecoration(labelText: 'Câu trả lời', errorText: error),
        onChanged: (value) => bloc.add(SurveyFormSetTextRequested(question.questionId, value)),
      ),
      SurveyQuestionType.number => TextFormField(
        initialValue: draft.number,
        keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
        decoration: InputDecoration(
          labelText: 'Nhập số',
          errorText: error,
          helperText: _readAs(draft.number),
        ),
        onChanged: (value) => bloc.add(SurveyFormSetNumberRequested(question.questionId, value)),
      ),
      SurveyQuestionType.rating => Wrap(
        spacing: AppSpacing.s2,
        children: [
          for (final score in ratingScale)
            ChoiceChip(
              label: Text('$score'),
              selected: draft.number == '$score',
              onSelected: (_) =>
                  bloc.add(SurveyFormSetNumberRequested(question.questionId, '$score')),
            ),
        ],
      ),
      SurveyQuestionType.singleChoice => _ChoiceQuestionOptions(
        draft: draft,
        bloc: bloc,
        question: question,
      ),
      SurveyQuestionType.multipleChoice => _MultipleChoiceOptions(
        draft: draft,
        bloc: bloc,
        question: question,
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
    return QuestionFrame(
      question: question,
      hint: hint,
      input: input,
      error: error,
      showsOwnError: showsOwnError,
    );
  }
}

/// How a number typed with separators will be sent, so "50.000" is never a surprise.
String? _readAs(String typed) {
  final value = typed.contains(RegExp(r'[.,]')) ? surveyNumber(typed) : null;
  return value == null ? null : 'Số sẽ gửi: ${formatVietnamNumber(value)}';
}

class _ChoiceQuestionOptions extends StatelessWidget {
  const _ChoiceQuestionOptions({required this.draft, required this.bloc, required this.question});

  final AnswerDraft draft;
  final SurveyFormBloc bloc;
  final SurveyQuestion question;

  @override
  Widget build(BuildContext context) {
    return RadioGroup<String>(
      groupValue: draft.optionIds.isEmpty ? null : draft.optionIds.first,
      onChanged: (value) => value == null
          ? null
          : bloc.add(SurveyFormSelectSingleRequested(question.questionId, value)),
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

class _MultipleChoiceOptions extends StatelessWidget {
  const _MultipleChoiceOptions({required this.draft, required this.bloc, required this.question});
  final AnswerDraft draft;
  final SurveyFormBloc bloc;
  final SurveyQuestion question;

  @override
  Widget build(BuildContext context) => Column(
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
            onChanged: (checked) => bloc.add(
              SurveyFormToggleMultipleRequested(
                question.questionId,
                option.optionId,
                checked ?? false,
              ),
            ),
          ),
        ),
    ],
  );
}
