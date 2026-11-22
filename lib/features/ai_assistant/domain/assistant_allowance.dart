class AssistantAllowance {
  const AssistantAllowance(this.maximumChars, this.limit, this.remaining, this.included);
  final int maximumChars, limit, remaining;
  final bool included;
}
