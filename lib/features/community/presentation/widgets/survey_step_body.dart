import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/error/app_failure.dart';

import '../../../../core/widgets/inline_alert.dart';

import '../../domain/community_messages.dart';
import '../../domain/community_models.dart';
import '../bloc/community_blocs.dart';

import 'community_widgets.dart';

import 'community_question_card.dart';

class SurveyStepBody extends StatelessWidget {
  const SurveyStepBody({
    super.key,
    required this.step,
    required this.survey,
    required this.bloc,
    required this.questions,
    required this.state,
  });

  final int step;
  final SurveyParticipation? survey;
  final SurveyFormBloc bloc;
  final List<SurveyQuestion> questions;
  final SurveyFormState state;

  @override
  Widget build(BuildContext context) {
    final survey = this.survey;
    return SafeArea(
      child: ListView(
        key: ValueKey('survey-step-$step'),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
        children: [
          if (state.loading) const LinearProgressIndicator(),
          if (survey == null && state.failure != null)
            FailureNotice(
              failure: state.failure!,
              message: state.submitted && state.failure!.category == FailureCategory.network
                  ? 'Doanh nghiệp đã trả lời khảo sát. Chưa thể tải thông tin đã gửi.'
                  : communityMessage(state.failure!, surveyCopy),
              onRetry: () => bloc.add(const SurveyFormLoadRequested()),
            ),
          if (survey != null) ...[
            // The survey's name, privacy and deadline over every question.
            Text(
              [
                survey.title,
                if (survey.anonymousResponse) 'ẩn danh',
                if (survey.closesAt != null) 'hạn ${when(survey.closesAt)}',
              ].join(' · '),
              style: AppTypography.bodyMedium.copyWith(fontSize: 14),
            ),
            if (step == 0) ...[
              if (survey.description != null) ...[
                const SizedBox(height: 6),
                Text(
                  survey.description!,
                  style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
                ),
              ],
              const SizedBox(height: 4),
              Text(
                survey.anonymousResponse
                    ? 'Hệ thống không lưu tài khoản hay doanh nghiệp cùng câu trả lời.'
                    : 'Câu trả lời được lưu kèm tài khoản và doanh nghiệp. Ban quản trị có quyền đọc sẽ xem được người gửi và nội dung trả lời.',
                style: AppTypography.caption,
              ),
            ],
            const SizedBox(height: 14),
            if (questions.isNotEmpty)
              ExcludeFocus(
                excluding: state.submitting,
                child: AbsorbPointer(
                  absorbing: state.submitting,
                  child: CommunityQuestionCard(
                    index: step,
                    question: questions[step],
                    state: state,
                  ),
                ),
              ),
            if (state.errors.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.s3),
              const InlineAlert(
                tone: AlertTone.danger,
                message: 'Vui lòng hoàn thành các câu được đánh dấu trước khi gửi.',
              ),
            ],
            if (state.failure != null) ...[
              const SizedBox(height: AppSpacing.s3),
              InlineAlert(
                tone: AlertTone.danger,
                message: communityMessage(state.failure!, surveyCopy),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
