import '../../../core/network/json_readers.dart';
import '../domain/assistant_models.dart';

AssistantCitation assistantCitationFromJson(Json json) => AssistantCitation(
  title: json['title'] as String?,
  excerpt: (json['excerpt'] as String?) ?? '',
  sourceType: (json['sourceType'] as String?) ?? '',
  externalDocumentId: (json['externalDocumentId'] as String?) ?? '',
  externalSourceId: (json['externalSourceId'] as String?) ?? '',
  score: (json['score'] as num?)?.toDouble(),
  sourceVersion: (json['sourceVersion'] as String?) ?? '',
);
AssistantAllowance assistantAllowanceFromJson(Json value) {
  final maximum = value['maxQuestionChars'];
  final benefits = value['allowances'];
  if (maximum is! int || maximum <= 0 || benefits is! List) {
    throw const FormatException('Invalid AI allowance');
  }
  final benefit = benefits
      .whereType<Map>()
      .where((b) => b['fieldName'] == 'aiQuestionsPerMonth')
      .single;
  final limit = benefit['limit'], remaining = benefit['remaining'];
  if (limit is! int || remaining is! int || limit < 0 || remaining < 0) {
    throw const FormatException('Invalid AI allowance');
  }
  return AssistantAllowance(maximum, limit, remaining, limit > 0);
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
  citations: value['citations'] is List
      ? (value['citations'] as List)
            .whereType<Map>()
            .map((row) => assistantCitationFromJson(Map<String, dynamic>.from(row)))
            .toList(growable: false)
      : const [],
);
