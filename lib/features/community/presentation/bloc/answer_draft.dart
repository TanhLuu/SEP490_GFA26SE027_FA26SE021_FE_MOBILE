/// Draft answer for one question; kept in the cubit so a failed validation never loses input.
final class AnswerDraft {
  const AnswerDraft({this.text = '', this.number = '', this.optionIds = const []});
  final String text;
  final String number;
  final List<String> optionIds;
}
