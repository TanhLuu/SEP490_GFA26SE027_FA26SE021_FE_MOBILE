import 'assistant_citation.dart';

class AssistantPolicy {
  const AssistantPolicy({this.disclaimer = ''});
  final String disclaimer;
}

class AssistantAnswer {
  const AssistantAnswer({
    required this.status,
    this.content,
    this.disclaimer = '',
    this.citations = const [],
  });
  final String status;
  final String? content;
  final String disclaimer;
  final List<AssistantCitation> citations;
}
