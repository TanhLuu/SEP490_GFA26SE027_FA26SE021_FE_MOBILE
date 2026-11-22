import 'package:flutter/material.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/community_models.dart';

class QuestionFrame extends StatelessWidget {
  final SurveyQuestion question;
  const QuestionFrame({
    super.key,
    required this.question,
    required this.hint,
    required this.input,
    required this.error,
    required this.showsOwnError,
  });

  final String hint;
  final Widget input;
  final String? error;
  final bool showsOwnError;

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            question.questionText,
            style: AppTypography.brandTitle.copyWith(
              fontSize: 28,
              height: 34 / 28,
              letterSpacing: -.6,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(hint, style: AppTypography.bodyMedium.copyWith(fontSize: 15)),
        const SizedBox(height: 22),
        input,
        if (error != null && !showsOwnError)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              error,
              style: AppTypography.caption.copyWith(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    );
  }
}
