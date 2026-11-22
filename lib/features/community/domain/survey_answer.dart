/// One answer as sent to `POST surveys/{id}/responses`; exactly one value kind per question type.
final class SurveyAnswer {
  const SurveyAnswer.text(this.questionId, String value)
    : textValue = value,
      numberValue = null,
      optionIds = null;
  const SurveyAnswer.number(this.questionId, num value)
    : textValue = null,
      numberValue = value,
      optionIds = null;
  const SurveyAnswer.options(this.questionId, List<String> ids)
    : textValue = null,
      numberValue = null,
      optionIds = ids;

  final String questionId;
  final String? textValue;
  final num? numberValue;
  final List<String>? optionIds;

  Map<String, Object> toJson() => {
    'questionId': questionId,
    'textValue': ?textValue,
    'numberValue': ?numberValue,
    'optionIds': ?optionIds,
  };
}
