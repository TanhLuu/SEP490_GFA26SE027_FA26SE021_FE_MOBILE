import 'community_models_helpers.dart';
import 'survey_question_type.dart';
import 'survey_option.dart';

final class SurveyQuestion {
  const SurveyQuestion({
    required this.questionId,
    required this.questionText,
    required this.type,
    required this.isRequired,
    this.options = const [],
  });

  factory SurveyQuestion.fromJson(Map<String, dynamic> row) {
    final options = communityList(row['options'] ?? const [])
      ..sort((a, b) => communityInt(a, 'sortOrder').compareTo(communityInt(b, 'sortOrder')));
    return SurveyQuestion(
      questionId: communityString(row, 'questionId'),
      questionText: communityString(row, 'questionText'),
      type: SurveyQuestionType.parse(communityString(row, 'questionType')),
      isRequired: communityBool(row, 'isRequired'),
      options: [
        for (final option in options)
          SurveyOption(communityString(option, 'optionId'), communityString(option, 'optionText')),
      ],
    );
  }

  final String questionId;
  final String questionText;
  final SurveyQuestionType type;
  final bool isRequired;
  final List<SurveyOption> options;
}
