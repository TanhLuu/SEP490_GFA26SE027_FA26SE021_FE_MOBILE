import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../domain/community_repository.dart';
import '../../domain/community_models.dart';
import 'community_blocs_helpers.dart';
import 'answer_draft.dart';

part 'survey_form_event.dart';

final class SurveyFormState {
  const SurveyFormState({
    this.survey,
    this.loading = true,
    this.answers = const {},
    this.errors = const {},
    this.submitting = false,
    this.failure,
    this.submittedAt,
    this.submitted = false,
  });
  final SurveyParticipation? survey;
  final bool loading;
  final Map<String, AnswerDraft> answers;
  final Map<String, String> errors;
  final bool submitting;
  final AppFailure? failure;
  final DateTime? submittedAt;
  final bool submitted;

  SurveyFormState copy({
    SurveyParticipation? survey,
    bool? loading,
    Map<String, AnswerDraft>? answers,
    Map<String, String>? errors,
    bool? submitting,
    AppFailure? failure,
    DateTime? submittedAt,
    bool? submitted,
  }) => SurveyFormState(
    survey: survey ?? this.survey,
    loading: loading ?? this.loading,
    answers: answers ?? this.answers,
    errors: errors ?? this.errors,
    submitting: submitting ?? this.submitting,
    failure: failure,
    submittedAt: submittedAt ?? this.submittedAt,
    submitted: submitted ?? this.submitted,
  );
}

class SurveyFormBloc extends Bloc<SurveyFormEvent, SurveyFormState> {
  SurveyFormBloc(this._repository, this._tenantId, this._surveyId)
    : super(const SurveyFormState()) {
    on<SurveyFormLoadRequested>(_onLoad);
    on<SurveyFormSetTextRequested>(_onSetText);
    on<SurveyFormSetNumberRequested>(_onSetNumber);
    on<SurveyFormSelectSingleRequested>(_onSelectSingle);
    on<SurveyFormToggleMultipleRequested>(_onToggleMultiple);
    on<SurveyFormSubmitted>(_onSubmit);
  }
  final CommunityRepository _repository;
  final String _tenantId;
  final String _surveyId;

  Future<void> _onLoad(SurveyFormLoadRequested event, Emitter<SurveyFormState> emit) async {
    emit(state.copy(loading: true));
    try {
      final survey = await _repository.survey(_tenantId, _surveyId);
      if (!isClosed) {
        emit(state.copy(survey: survey, loading: false, submitted: survey.alreadySubmitted));
      }
    } catch (error) {
      if (!isClosed) {
        final failure = communityFailure(error);
        emit(
          failure.code == 'TENANT_NOT_ACTIVE'
              ? SurveyFormState(loading: false, failure: failure)
              : state.copy(loading: false, failure: failure),
        );
      }
    }
  }

  void _update(
    Emitter<SurveyFormState> emit,
    String questionId,
    AnswerDraft Function(AnswerDraft) change,
  ) {
    final answers = Map.of(state.answers);
    answers[questionId] = change(answers[questionId] ?? const AnswerDraft());
    final errors = Map.of(state.errors)..remove(questionId);
    emit(state.copy(answers: answers, errors: errors));
  }

  void _onSetText(SurveyFormSetTextRequested event, Emitter<SurveyFormState> emit) {
    final SurveyFormSetTextRequested(:questionId, :value) = event;
    return _update(
      emit,
      questionId,
      (a) => AnswerDraft(text: value, number: a.number, optionIds: a.optionIds),
    );
  }

  void _onSetNumber(SurveyFormSetNumberRequested event, Emitter<SurveyFormState> emit) {
    final SurveyFormSetNumberRequested(:questionId, :value) = event;
    return _update(
      emit,
      questionId,
      (a) => AnswerDraft(text: a.text, number: value, optionIds: a.optionIds),
    );
  }

  void _onSelectSingle(SurveyFormSelectSingleRequested event, Emitter<SurveyFormState> emit) {
    final SurveyFormSelectSingleRequested(:questionId, :optionId) = event;
    return _update(
      emit,
      questionId,
      (a) => AnswerDraft(text: a.text, number: a.number, optionIds: [optionId]),
    );
  }

  void _onToggleMultiple(SurveyFormToggleMultipleRequested event, Emitter<SurveyFormState> emit) {
    final SurveyFormToggleMultipleRequested(:questionId, :optionId, :selected) = event;
    return _update(
      emit,
      questionId,
      (a) => AnswerDraft(
        text: a.text,
        number: a.number,
        optionIds: selected
            ? {...a.optionIds, optionId}.toList()
            : a.optionIds.where((id) => id != optionId).toList(),
      ),
    );
  }

  static bool _answered(SurveyQuestion question, AnswerDraft draft) => switch (question.type) {
    SurveyQuestionType.text => draft.text.trim().isNotEmpty,
    SurveyQuestionType.number || SurveyQuestionType.rating => draft.number.trim().isNotEmpty,
    _ => draft.optionIds.isNotEmpty,
  };

  Future<void> _onSubmit(SurveyFormSubmitted event, Emitter<SurveyFormState> emit) async {
    final survey = state.survey;
    if (survey == null || state.submitting || state.submitted) return;
    final errors = <String, String>{};
    final answers = <SurveyAnswer>[];
    for (final question in survey.questions) {
      final draft = state.answers[question.questionId] ?? const AnswerDraft();
      if (!_answered(question, draft)) {
        if (question.isRequired) errors[question.questionId] = 'Câu hỏi này bắt buộc.';
        continue;
      }
      switch (question.type) {
        case SurveyQuestionType.text:
          if (draft.text.length > 10000) {
            errors[question.questionId] = 'Câu trả lời tối đa 10.000 ký tự.';
          } else {
            answers.add(SurveyAnswer.text(question.questionId, draft.text.trim()));
          }
        case SurveyQuestionType.number || SurveyQuestionType.rating:
          final raw = draft.number.trim();
          if (question.type == SurveyQuestionType.rating && !RegExp(r'^[1-5]$').hasMatch(raw)) {
            errors[question.questionId] = 'Chọn điểm từ 1 đến 5.';
          } else if (!communityDecimal.hasMatch(raw)) {
            errors[question.questionId] = 'Nhập một số (tối đa 4 chữ số thập phân).';
          } else {
            answers.add(
              SurveyAnswer.number(question.questionId, num.parse(raw.replaceAll(',', '.'))),
            );
          }
        case SurveyQuestionType.singleChoice || SurveyQuestionType.multipleChoice:
          answers.add(SurveyAnswer.options(question.questionId, draft.optionIds));
      }
    }
    if (errors.isNotEmpty) {
      emit(state.copy(errors: errors));
      return;
    }
    emit(state.copy(submitting: true, errors: const {}));
    try {
      final submittedAt = await _repository.submitSurvey(_tenantId, _surveyId, answers);
      if (!isClosed) emit(state.copy(submitting: false, submittedAt: submittedAt, submitted: true));
    } catch (error) {
      if (!isClosed) {
        final failure = communityFailure(error);
        emit(
          failure.code == 'TENANT_NOT_ACTIVE'
              ? SurveyFormState(loading: false, failure: failure)
              : state.copy(submitting: false, failure: failure),
        );
      }
    }
  }
}
