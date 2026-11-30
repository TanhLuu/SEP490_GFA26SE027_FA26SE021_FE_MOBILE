import '../../../core/network/json_readers.dart';
import '../../../core/error/app_failure.dart';
import '../domain/assistant_models.dart';

AssistantCitation assistantCitationFromJson(Json json) => AssistantCitation(
  title: json['title'] as String?,
  excerpt: (json['excerpt'] as String?) ?? '',
  sourceType: (json['sourceType'] as String?) ?? '',
  externalDocumentId: (json['externalDocumentId'] as String?) ?? '',
  externalSourceId: (json['externalSourceId'] as String?) ?? '',
  score: (json['score'] as num?)?.toDouble(),
  sourceVersion: (json['sourceVersion'] as String?) ?? '',
  supports: (json['supports'] as List?)?.whereType<String>().toList(growable: false) ?? const [],
);
AssistantAllowance assistantAllowanceFromJson(Json value) {
  final maximum = value['maxQuestionChars'];
  final benefits = value['allowances'];
  const invalid = AppFailure(FailureCategory.unexpected, code: 'AI_ALLOWANCE_INVALID_RESPONSE');
  if (benefits is! List) {
    throw invalid;
  }
  final benefit = benefits
      .whereType<Map>()
      .where((b) => b['fieldName'] == 'aiQuestionsPerMonth')
      .toList(growable: false);
  if (benefit.length != 1) throw invalid;
  final limit = benefit.single['limit'], remaining = benefit.single['remaining'];
  if (limit is! int || remaining is! int || limit < 0 || remaining < 0 || remaining > limit) {
    throw invalid;
  }
  // A zero AI allowance legitimately has no question-length configuration.
  // A positive allowance must still carry a verified, positive character limit.
  if ((maximum != null && (maximum is! int || maximum <= 0)) || (limit > 0 && maximum == null)) {
    throw invalid;
  }
  return AssistantAllowance(maximum as int?, limit, remaining, limit > 0);
}

AssistantPolicy assistantPolicyFromJson(Json value) =>
    AssistantPolicy(disclaimer: textOf(value, 'disclaimer'));
AssistantAnswer assistantAnswerFromJson(Json value) => AssistantAnswer(
  status: textOf(value, 'status'),
  content: value['content'] is String ? value['content'] as String : null,
  disclaimer: value['disclaimer'] as String?,
  duplicate: value['duplicate'] == true,
  noEvidence: value['noEvidence'] == true,
  executionId: value['executionId'] as String?,
  retrievedChunkCount: value['retrievedChunkCount'] as int?,
  readCoverage: assistantReadCoverageFromJson(value['readCoverage']),
  citations: value['citations'] is List
      ? (value['citations'] as List)
            .whereType<Map>()
            .map((row) => assistantCitationFromJson(Map<String, dynamic>.from(row)))
            .toList(growable: false)
      : const [],
);

AssistantReadingProgress? assistantReadingProgressFromJson(Json value) {
  final stage = switch (value['stage']) {
    'SEARCHING' => AssistantReadStage.searching,
    'READING' => AssistantReadStage.reading,
    'SYNTHESIZING' => AssistantReadStage.synthesizing,
    _ => null,
  };
  final completed = value['completed'], total = value['total'];
  if (stage == null ||
      completed is! int ||
      total is! int ||
      completed < 0 ||
      total < completed ||
      total > 24) {
    return null;
  }
  return AssistantReadingProgress(stage, completed, total);
}

AssistantReadCoverage? assistantReadCoverageFromJson(Object? value) {
  if (value is! Map) return null;
  final selected = value['documentsSelected'],
      read = value['documentsRead'],
      chunks = value['chunksRead'],
      available = value['chunksAvailable'],
      calls = value['readCalls'],
      partial = value['partial'];
  if (selected is! int ||
      read is! int ||
      chunks is! int ||
      calls is! int ||
      partial is! bool ||
      selected < read ||
      read < 0 ||
      chunks < 0 ||
      calls < 1 ||
      calls > 24 ||
      (available != null && (available is! int || available < chunks))) {
    return null;
  }
  return AssistantReadCoverage(
    documentsSelected: selected,
    documentsRead: read,
    chunksRead: chunks,
    chunksAvailable: available as int?,
    readCalls: calls,
    partial: partial,
  );
}

AssistantDocument assistantDocumentFromJson(Json value) {
  final id = value['documentId'], title = value['title'], version = value['sourceVersion'];
  if (id is! String ||
      id.isEmpty ||
      title is! String ||
      title.trim().isEmpty ||
      version is! int ||
      version < 1) {
    throw const FormatException('Invalid assistant document');
  }
  return AssistantDocument(id, title, version);
}
