/// The company's own answer to one question, read back after submitting.
final class SurveyOwnAnswer {
  const SurveyOwnAnswer({this.text, this.number, this.optionIds = const []});
  final String? text;
  final num? number;
  final List<String> optionIds;
}
