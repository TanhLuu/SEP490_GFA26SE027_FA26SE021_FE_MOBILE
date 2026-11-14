import '../../../core/error/app_failure.dart';

enum SurveyQuestionType {
  singleChoice('SINGLE_CHOICE'),
  multipleChoice('MULTIPLE_CHOICE'),
  text('TEXT'),
  rating('RATING'),
  number('NUMBER');

  const SurveyQuestionType(this.code);
  final String code;

  static SurveyQuestionType parse(String code) => values.firstWhere(
    (type) => type.code == code,
    orElse: () => throw const AppFailure(FailureCategory.unexpected),
  );
}
