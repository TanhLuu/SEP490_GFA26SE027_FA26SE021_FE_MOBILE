import 'community_models_helpers.dart';

final class SurveySummary {
  const SurveySummary({
    required this.surveyId,
    required this.title,
    required this.anonymousResponse,
    this.alreadySubmitted = false,
    this.closesAt,
    this.status = '',
  });

  factory SurveySummary.fromJson(Map<String, dynamic> row) => SurveySummary(
    surveyId: communityString(row, 'surveyId'),
    title: communityString(row, 'title'),
    anonymousResponse: communityBool(row, 'anonymousResponse'),
    alreadySubmitted: row['alreadySubmitted'] == true,
    closesAt: communityDate(row, 'closesAt'),
    status: communityOptional(row, 'status') ?? '',
  );

  final String surveyId;
  final String title;
  final bool anonymousResponse;
  final bool alreadySubmitted;
  final DateTime? closesAt;

  /// Display status: OPEN, SCHEDULED, CLOSED or CANCELLED.
  final String status;
}
