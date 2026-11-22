import 'assistant_citation.dart';
import 'assistant_reading.dart';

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
    this.duplicate = false,
    this.noEvidence = false,
    this.executionId,
    this.readCoverage,
    this.retrievedChunkCount,
  });
  final String status;
  final String? content;
  final String? disclaimer;
  final List<AssistantCitation> citations;
  final AssistantReadCoverage? readCoverage;
  final bool duplicate, noEvidence;
  final String? executionId;
  final int? retrievedChunkCount;
}
