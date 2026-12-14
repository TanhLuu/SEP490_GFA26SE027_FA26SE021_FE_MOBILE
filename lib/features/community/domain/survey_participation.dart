import 'community_models_helpers.dart';
import 'survey_question.dart';
import 'survey_own_answer.dart';

/// Participant view of an OPEN survey (`GET surveys/{id}/participation`).
final class SurveyParticipation {
  const SurveyParticipation({
    required this.surveyId,
    required this.title,
    required this.anonymousResponse,
    this.alreadySubmitted = false,
    required this.questions,
    this.description,
    this.closesAt,
    this.status = 'OPEN',
    this.submittedAt,
    this.myAnswers = const {},
    this.cancellationReason,
  });

  factory SurveyParticipation.fromJson(Object? value) {
    final row = communityMap(value);
    final questions = communityList(row['questions'])
      ..sort((a, b) => communityInt(a, 'sortOrder').compareTo(communityInt(b, 'sortOrder')));
    final anonymous = communityBool(row, 'anonymousResponse');
    return SurveyParticipation(
      surveyId: communityString(row, 'surveyId'),
      title: communityString(row, 'title'),
      description: communityOptional(row, 'description'),
      anonymousResponse: anonymous,
      alreadySubmitted: row['alreadySubmitted'] == true,
      closesAt: communityDate(row, 'closesAt'),
      questions: questions.map(SurveyQuestion.fromJson).toList(),
      status: communityOptional(row, 'status') ?? 'OPEN',
      submittedAt: anonymous ? null : communityDate(row, 'submittedAt'),
      cancellationReason: communityOptional(row, 'cancellationReason'),
      myAnswers: anonymous
          ? const {}
          : {
              for (final answer in communityList(row['myAnswers'] ?? const []))
                communityString(answer, 'questionId'): SurveyOwnAnswer(
                  text: communityOptional(answer, 'textValue'),
                  number: answer['numberValue'] is num ? answer['numberValue'] as num : null,
                  optionIds: [for (final id in answer['optionIds'] as List? ?? const []) '$id'],
                ),
            },
    );
  }

  final String surveyId;
  final String title;
  final String? description;
  final bool anonymousResponse;
  final bool alreadySubmitted;
  final DateTime? closesAt;
  final List<SurveyQuestion> questions;

  /// Display status: OPEN, SCHEDULED, CLOSED or CANCELLED.
  final String status;
  bool get cancelled => status == 'CANCELLED';

  /// Why the association cancelled the survey.
  final String? cancellationReason;

  /// Closed, or not open yet: no questionnaire, no answers accepted (MSG46).
  bool get notAccepting => status == 'CLOSED' || status == 'SCHEDULED';

  /// When the company's own (not anonymous) response was sent, with its answers by question.
  final DateTime? submittedAt;
  final Map<String, SurveyOwnAnswer> myAnswers;
}
