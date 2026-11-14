part of 'verification_case_card.dart';

class _CaseDecision extends StatelessWidget {
  const _CaseDecision({required this.view, required this.company});
  final VerificationCaseView view;
  final CompanyRecord company;
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final item = caseOf(view), kind = caseKind(view), status = caseStatus(view);
    final proposals = verificationProposalKeys.entries
        .where((e) => item.proposal(e.value).isNotEmpty)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s3,
      children: [
        if (kind == 'REVERIFICATION')
          InlineAlert(
            tone: AlertTone.warning,
            title: 'Nội dung từ quản trị nền tảng',
            message:
                '${item.decisionReason.isEmpty ? item.reason : item.decisionReason} Hạn nộp: ${verificationDate(item.dueAt)}.',
          )
        else ...[
          Text('Lý do: ${item.reason}'),
          if (item.decisionReason.isNotEmpty)
            InlineAlert(
              tone: status == 'REJECTED' ? AlertTone.danger : AlertTone.warning,
              title: 'Phản hồi của quản trị nền tảng',
              message: item.decisionReason,
            ),
          for (final (index, entry) in proposals.indexed)
            DListRow(
              title: verifiedFieldLabels[entry.key] ?? entry.key,
              subtitle:
                  '${company.text(entry.key).isEmpty ? 'Không có' : company.text(entry.key)} → ${item.proposal(entry.value)}',
              last: index == proposals.length - 1,
            ),
        ],
      ],
    );
  }
}
