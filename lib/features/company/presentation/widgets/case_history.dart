part of 'verification_case_card.dart';

class _CaseHistory extends StatelessWidget {
  const _CaseHistory({required this.view});
  final VerificationCaseView view;
  @override
  Widget build(BuildContext context) {
    final history = view.history;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s3,
      children: [
        const Text('Diễn biến:'),
        if ((view.record.dueAt ?? '').isNotEmpty)
          Text('Hạn nộp của yêu cầu: ${verificationDate(view.record.dueAt)}'),
        for (final entry in history)
          Text(
            '• ${verificationStepLabel(entry.fromStatus, entry.toStatus)} · ${verificationDate(entry.changedAt)}${entry.reason.isEmpty ? '' : '\n  ${entry.reason}'}',
          ),
      ],
    );
  }
}
