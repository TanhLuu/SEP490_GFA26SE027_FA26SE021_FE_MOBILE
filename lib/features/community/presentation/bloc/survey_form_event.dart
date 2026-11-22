part of 'survey_form_bloc.dart';

sealed class SurveyFormEvent {
  const SurveyFormEvent();
}

final class SurveyFormLoadRequested extends SurveyFormEvent {
  const SurveyFormLoadRequested();
}

final class SurveyFormSetTextRequested extends SurveyFormEvent {
  const SurveyFormSetTextRequested(this.questionId, this.value);
  final String questionId;
  final String value;
}

final class SurveyFormSetNumberRequested extends SurveyFormEvent {
  const SurveyFormSetNumberRequested(this.questionId, this.value);
  final String questionId;
  final String value;
}

final class SurveyFormSelectSingleRequested extends SurveyFormEvent {
  const SurveyFormSelectSingleRequested(this.questionId, this.optionId);
  final String questionId;
  final String optionId;
}

final class SurveyFormToggleMultipleRequested extends SurveyFormEvent {
  const SurveyFormToggleMultipleRequested(this.questionId, this.optionId, this.selected);
  final String questionId;
  final String optionId;
  final bool selected;
}

final class SurveyFormSubmitted extends SurveyFormEvent {
  const SurveyFormSubmitted();
}
