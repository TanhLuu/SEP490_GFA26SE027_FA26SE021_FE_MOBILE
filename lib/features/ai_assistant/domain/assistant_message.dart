import 'assistant_citation.dart';

class AssistantMessage {
  const AssistantMessage(this.role, this.text, {this.disclaimer = '', this.citations = const []});
  final String role, text, disclaimer;
  final List<AssistantCitation> citations;
}
