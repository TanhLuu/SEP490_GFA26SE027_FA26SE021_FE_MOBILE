/// Draft answer for one question; kept in the bloc so a failed validation never loses input.
final class AnswerDraft {
  const AnswerDraft({this.text = '', this.number = '', this.optionIds = const []});
  final String text;
  final String number;
  final List<String> optionIds;

  bool get isEmpty => text.trim().isEmpty && number.trim().isEmpty && optionIds.isEmpty;
}
