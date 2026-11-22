final class VotingOptionResult {
  const VotingOptionResult(this.optionText, this.count, this.percentage, {this.id = ''});
  final String id;
  final String optionText;
  final int count;
  final double percentage;
}
