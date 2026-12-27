import 'package:flutter/material.dart';
import '../../../../core/widgets/d_list.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../../core/widgets/unsaved_changes.dart';
import '../../../../core/widgets/status_message_view.dart';

import '../../domain/community_models.dart';
import '../bloc/community_blocs.dart';

import 'community_widgets.dart';

import 'community_survey_form_list.dart';
import 'community_survey_progress.dart';
import 'survey_step_body.dart';

/// Design D: one question per page with the survey name above it, "Trước" / "Tiếp" at the
/// bottom and "Gửi câu trả lời" on the last page. Answers live in [SurveyFormBloc] as before.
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
  Widget build(BuildContext context) => BlocConsumer<SurveyFormBloc, SurveyFormState>(
    // A failed submit opens the first question that still needs an answer.
    listenWhen: (previous, next) => previous.errors != next.errors && next.errors.isNotEmpty,
    listener: (context, state) {
      final questions = state.survey?.questions ?? const <SurveyQuestion>[];
      final first = questions.indexWhere((q) => state.errors.containsKey(q.questionId));
      if (first >= 0) _go(first);
    },
    builder: (context, state) {
      final bloc = context.read<SurveyFormBloc>();
      final survey = state.survey;
      // Opened again from "Đã trả lời": the survey and its standing, not a fresh confirmation.
      if (survey != null &&
          ((state.submitted && state.submittedAt == null) ||
              ((survey.cancelled || survey.notAccepting) && !state.submitted))) {
        return Scaffold(
          appBar: dLargeTitleBar('Khảo sát'),
          body: CommunitySurveyFormList(survey: survey, state: state),
        );
      }
      if (state.submitted && survey != null) {
        return Scaffold(
          appBar: dLargeTitleBar('Khảo sát'),
          body: StatusMessageView(
            icon: Icons.check_circle_outline,
            title: 'Đã gửi câu trả lời',
            message: survey.anonymousResponse
                ? 'Doanh nghiệp đã tham gia khảo sát ẩn danh này.'
                : 'Hệ thống đã ghi nhận lúc ${when(state.submittedAt)}. Câu trả lời được lưu kèm tài khoản và doanh nghiệp. Ban quản trị có quyền đọc sẽ xem được người gửi và nội dung trả lời.',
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
      return UnsavedChanges(
        dirty: state.unsent,
        child: _SurveyFormScaffold(
          questions: questions,
          step: step,
          survey: survey,
          last: last,
          bloc: bloc,
          state: state,
          go: _go,
        ),
      );
    },
  );
}

class _SurveyFormScaffold extends StatelessWidget {
  const _SurveyFormScaffold({
    required this.questions,
    required this.step,
    required this.survey,
    required this.last,
    required this.bloc,
    required this.state,
    required this.go,
  });

  final List<SurveyQuestion> questions;
  final int step;
  final SurveyParticipation? survey;
  final bool last;
  final SurveyFormBloc bloc;
  final SurveyFormState state;
  final void Function(int) go;

  /// Answers cannot be changed once sent, so complete ones are confirmed first; incomplete ones
  /// go straight to the bloc, which points at the questions to fix.
  Future<void> _submit(BuildContext context) async {
    if (state.check().errors.isEmpty &&
        !await showConfirmSheet(
          context,
          title: 'Gửi câu trả lời?',
          message: 'Sau khi gửi, bạn không sửa được câu trả lời.',
          confirmLabel: 'Gửi câu trả lời',
        )) {
      return;
    }
    if (!bloc.isClosed) bloc.add(const SurveyFormSubmitted());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: questions.isEmpty
          ? dLargeTitleBar('Khảo sát')
          : dWidgetTitleBar(CommunitySurveyProgress(answered: step + 1, total: questions.length)),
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
                              onPressed: () => _submit(context),
                            )
                          : FilledButton(onPressed: () => go(step + 1), child: const Text('Tiếp')),
                    ),
                  ],
                ),
              ),
            ),
      body: SurveyStepBody(
        step: step,
        survey: survey,
        bloc: bloc,
        questions: questions,
        state: state,
      ),
    );
  }
}
