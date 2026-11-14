import 'package:flutter/material.dart';
import '../../../../core/widgets/d_list.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../core/widgets/loading_button.dart';
import '../../../../core/widgets/status_message_view.dart';

import '../../domain/community_models.dart';
import '../bloc/community_cubits.dart';

import 'community_widgets.dart';

import 'community_survey_form_list.dart';
import 'community_survey_progress.dart';
import 'community_survey_form_content.dart';

/// Design D: one question per page with the survey name above it, "Trước" / "Tiếp" at the
/// bottom and "Gửi câu trả lời" on the last page. Answers live in [SurveyFormCubit] as before.
class CommunitySurveyForm extends StatefulWidget {
  const CommunitySurveyForm({super.key});

  @override
  State<CommunitySurveyForm> createState() => _SurveyFormState();
}

class _SurveyFormState extends State<CommunitySurveyForm> {
  int _step = 0;

  void _go(int step) {
    FocusScope.of(context).unfocus();
    setState(() => _step = step);
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<SurveyFormCubit, SurveyFormState>(
    // A failed submit opens the first question that still needs an answer.
    listenWhen: (previous, next) => previous.errors != next.errors && next.errors.isNotEmpty,
    listener: (context, state) {
      final questions = state.survey?.questions ?? const <SurveyQuestion>[];
      final first = questions.indexWhere((q) => state.errors.containsKey(q.questionId));
      if (first >= 0) _go(first);
    },
    builder: (context, state) {
      final cubit = context.read<SurveyFormCubit>();
      final survey = state.survey;
      // Opened again from "Đã trả lời": the survey and its standing, not a fresh confirmation.
      if (survey != null &&
          ((state.submitted && state.submittedAt == null) ||
              (survey.cancelled && !state.submitted))) {
        return Scaffold(
          appBar: AppBar(),
          body: CommunitySurveyFormList(survey: survey, state: state),
        );
      }
      if (state.submitted && survey != null) {
        return Scaffold(
          appBar: dLargeTitleBar('Khảo sát'),
          body: StatusMessageView(
            icon: Icons.check_circle_outline,
            title: 'Đã gửi câu trả lời',
            message:
                '${state.submittedAt == null ? 'Doanh nghiệp đã tham gia khảo sát này.' : 'Hệ thống đã ghi nhận lúc ${when(state.submittedAt)}.'} ${survey.anonymousResponse ? 'Khảo sát ẩn danh: câu trả lời không được lưu kèm tài khoản hay doanh nghiệp.' : 'Câu trả lời được ghi nhận theo doanh nghiệp của bạn.'}',
            actions: [
              FilledButton(
                onPressed: () => context.pop(),
                child: const Text('Về danh sách khảo sát'),
              ),
            ],
          ),
        );
      }
      final questions = survey?.questions ?? const <SurveyQuestion>[];
      final step = questions.isEmpty ? 0 : _step.clamp(0, questions.length - 1);
      final last = questions.isEmpty || step == questions.length - 1;
      return _SurveyFormContent(
        questions: questions,
        step: step,
        survey: survey,
        last: last,
        cubit: cubit,
        state: state,
        go: _go,
      );
    },
  );
}

class _SurveyFormContent extends StatelessWidget {
  const _SurveyFormContent({
    required this.questions,
    required this.step,
    required this.survey,
    required this.last,
    required this.cubit,
    required this.state,
    required this.go,
  });

  final List<SurveyQuestion> questions;
  final int step;
  final SurveyParticipation? survey;
  final bool last;
  final SurveyFormCubit cubit;

  final SurveyFormState state;

  final void Function(int) go;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final questions = this.questions;
    final step = this.step;
    final survey = this.survey;
    final last = this.last;
    final cubit = this.cubit;
    final state = this.state;
    final go = this.go;
    return Scaffold(
      appBar: AppBar(
        title: questions.isEmpty
            ? null
            : CommunitySurveyProgress(answered: step + 1, total: questions.length),
      ),
      bottomNavigationBar: survey == null
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Row(
                  children: [
                    if (step > 0) ...[
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.subtle,
                          foregroundColor: AppColors.textPrimary,
                        ),
                        onPressed: state.submitting ? null : () => go(step - 1),
                        child: const Text('Trước'),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: last
                          ? LoadingButton(
                              label: 'Gửi câu trả lời',
                              loading: state.submitting,
                              onPressed: cubit.submit,
                            )
                          : FilledButton(onPressed: () => go(step + 1), child: const Text('Tiếp')),
                    ),
                  ],
                ),
              ),
            ),
      body: CommunitySurveyFormContent(
        step: step,
        survey: survey,
        cubit: cubit,
        questions: questions,
        state: state,
      ),
    );
  }
}
