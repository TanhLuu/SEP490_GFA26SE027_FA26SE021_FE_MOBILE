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

  bool get canEdit => !loading && !submitting && !submitted && survey?.status == 'OPEN';

  /// Answers typed here and not sent yet; leaving would lose them.
  bool get unsent => canEdit && answers.values.any((draft) => !draft.isEmpty);

  /// The answers ready to send, and what is wrong with the others by question.
  ({List<SurveyAnswer> answers, Map<String, String> errors}) check() {
    final errors = <String, String>{};
    final ready = <SurveyAnswer>[];
    for (final question in survey?.questions ?? const <SurveyQuestion>[]) {
      final draft = answers[question.questionId] ?? const AnswerDraft();
      if (!_answered(question, draft)) {
        if (question.isRequired) errors[question.questionId] = 'Câu hỏi này bắt buộc.';
        continue;
      }
      switch (question.type) {
        case SurveyQuestionType.text:
          if (draft.text.length > 10000) {
            errors[question.questionId] = 'Câu trả lời tối đa 10.000 ký tự.';
          } else {
            ready.add(SurveyAnswer.text(question.questionId, draft.text.trim()));
          }
        case SurveyQuestionType.number || SurveyQuestionType.rating:
          final raw = draft.number.trim();
          final value = surveyNumber(raw);
          if (question.type == SurveyQuestionType.rating && !RegExp(r'^[1-5]$').hasMatch(raw)) {
            errors[question.questionId] = 'Chọn điểm từ 1 đến 5.';
          } else if (value == null) {
            errors[question.questionId] = 'Nhập một số (tối đa 4 chữ số thập phân).';
          } else {
            ready.add(SurveyAnswer.number(question.questionId, value));
          }
        case SurveyQuestionType.singleChoice || SurveyQuestionType.multipleChoice:
          ready.add(SurveyAnswer.options(question.questionId, draft.optionIds));
      }
    }
    return (answers: ready, errors: errors);
  }

  static bool _answered(SurveyQuestion question, AnswerDraft draft) => switch (question.type) {
    SurveyQuestionType.text => draft.text.trim().isNotEmpty,
    SurveyQuestionType.number || SurveyQuestionType.rating => draft.number.trim().isNotEmpty,
    _ => draft.optionIds.isNotEmpty,
  };

  SurveyFormState copy({
    Map<String, AnswerDraft>? answers,
    Map<String, String>? errors,
    bool? submitting,
    AppFailure? failure,
  }) => SurveyFormState(
    survey: survey,
    loading: loading,
    answers: answers ?? this.answers,
    errors: errors ?? this.errors,
    submitting: submitting ?? this.submitting,
    failure: failure,
    submittedAt: submittedAt,
    submitted: submitted,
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
  bool _reading = false;

  Future<void> _onLoad(SurveyFormLoadRequested event, Emitter<SurveyFormState> emit) async {
    if (_reading || state.submitting) return;
    await _read(emit, submitted: state.submitted);
  }

  Future<void> _read(
    Emitter<SurveyFormState> emit, {
    bool submitted = false,
    AppFailure? rejection,
  }) async {
    _reading = true;
    final drafts = submitted ? const <String, AnswerDraft>{} : state.answers;
    emit(SurveyFormState(answers: drafts, submitted: submitted));
    try {
      final survey = await _repository.survey(_tenantId, _surveyId);
      if (!isClosed) {
        final answered = submitted || survey.alreadySubmitted;
        final editable = !answered && survey.status == 'OPEN';
        emit(
          SurveyFormState(
            survey: survey,
            loading: false,
            submitted: answered,
            answers: editable ? drafts : const {},
            failure: editable ? rejection : null,
          ),
        );
      }
    } catch (error) {
      if (!isClosed) {
        final failure = communityFailure(error);
        emit(
          SurveyFormState(
            loading: false,
            failure: failure,
            submitted: submitted,
            answers: communityAccessLost(failure) || failure.category == FailureCategory.notFound
                ? const {}
                : drafts,
          ),
        );
      }
    } finally {
      _reading = false;
    }
  }

  void _update(
    Emitter<SurveyFormState> emit,
    String questionId,
    AnswerDraft Function(AnswerDraft) change,
  ) {
    if (!state.canEdit) return;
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

  Future<void> _onSubmit(SurveyFormSubmitted event, Emitter<SurveyFormState> emit) async {
    final survey = state.survey;
    if (survey == null || !state.canEdit) return;
    final (:answers, :errors) = state.check();
    if (errors.isNotEmpty) {
      emit(state.copy(errors: errors));
      return;
    }
    emit(state.copy(submitting: true, errors: const {}));
    try {
      final submittedAt = await _repository.submitSurvey(_tenantId, _surveyId, answers);
      if (isClosed) return;
      if (submittedAt == null) {
        await _read(emit, submitted: true);
        return;
      }
      emit(
        SurveyFormState(survey: survey, loading: false, submittedAt: submittedAt, submitted: true),
      );
    } catch (error) {
      if (!isClosed) {
        final failure = communityFailure(error);
        if (communityAccessLost(failure)) {
          emit(SurveyFormState(loading: false, failure: failure));
        } else if (failure.category == FailureCategory.conflict ||
            failure.category == FailureCategory.notFound) {
          await _read(emit, rejection: failure);
        } else {
          emit(state.copy(submitting: false, failure: failure));
        }
      }
    }
  }
}
