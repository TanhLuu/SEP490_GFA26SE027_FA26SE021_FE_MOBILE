import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/community_models.dart';
import '../bloc/community_blocs.dart';
import '../community_routes.dart';

import 'community_widgets.dart';

import 'community_survey_standing.dart';
import 'community_own_answer.dart';

class CommunitySurveyFormList extends StatelessWidget {
  const CommunitySurveyFormList({super.key, required this.survey, required this.state});

  final SurveyParticipation survey;
  final SurveyFormState state;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text(
          [
            'Khảo sát',
            if (survey.anonymousResponse) 'ẩn danh',
            if (survey.closesAt != null) 'hạn ${when(survey.closesAt)}',
          ].join(' · '),
          style: AppTypography.bodyMedium.copyWith(fontSize: 14),
        ),
        const SizedBox(height: 8),
        Semantics(
          header: true,
          child: Text(
            survey.title,
            style: AppTypography.brandTitle.copyWith(
              fontSize: 28,
              height: 34 / 28,
              letterSpacing: -.6,
            ),
          ),
        ),
        if (survey.description != null) ...[
          const SizedBox(height: 8),
          Text(
            survey.description!,
            style: AppTypography.bodyLarge.copyWith(color: AppColors.textSecondary),
          ),
        ],
        const SizedBox(height: 22),
        CommunitySurveyStanding(survey: survey, submitted: state.submitted),
        // The company's own answers, read-only (surveys that are not anonymous).
        if (state.submitted &&
            !survey.cancelled &&
            !survey.anonymousResponse &&
            survey.myAnswers.isNotEmpty) ...[
          const SizedBox(height: 26),
          Text(
            'Câu trả lời của doanh nghiệp',
            style: AppTypography.titleLarge.copyWith(
              fontSize: 22,
              height: 28 / 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -.3,
            ),
          ),
          for (final (index, question) in survey.questions.indexed)
            CommunityOwnAnswer(
              index: index,
              question: question,
              answer: survey.myAnswers[question.questionId],
              last: index == survey.questions.length - 1,
            ),
        ],
        if (survey.cancelled || (survey.notAccepting && !state.submitted)) ...[
          const SizedBox(height: 22),
          FilledButton(
            onPressed: () => context.canPop() ? context.pop() : context.go(communitySurveysPath),
            child: const Text('Quay lại danh sách'),
          ),
        ],
      ],
    );
  }
}
