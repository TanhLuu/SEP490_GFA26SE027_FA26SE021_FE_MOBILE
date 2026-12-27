part of 'verification_case_card.dart';

class _CaseDecision extends StatelessWidget {
  const _CaseDecision({required this.view, required this.company});
  final VerificationCaseView view;
  final CompanyRecord company;
  @override
  Widget build(BuildContext context) {
    final item = caseOf(view), kind = caseKind(view), status = caseStatus(view);
    final proposals = verificationProposalKeys.entries
        .where((e) => item.proposal(e.value).isNotEmpty)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s3,
      children: [
        if (view.selfSubmitted)
          InlineAlert(
            title: item.decisionReason.isEmpty
                ? 'Giấy tờ doanh nghiệp tự bổ sung'
                : 'Phản hồi của quản trị nền tảng',
            message: [
              if (item.decisionReason.isNotEmpty) item.decisionReason,
              ?verificationDeadline(view),
              if (status == 'AWAITING_OWNER' && !view.overdue)
                'Quá hạn thì hồ sơ tự đóng. Doanh nghiệp không bị tạm đình chỉ.',
            ].join('\n'),
          )
        else if (kind == 'REVERIFICATION') ...[
          InlineAlert(
            tone: view.overdue && item.enforced ? AlertTone.danger : AlertTone.warning,
            title: 'Yêu cầu từ quản trị nền tảng',
            message: [
              item.decisionReason.isEmpty ? item.reason : item.decisionReason,
              ?verificationDeadline(view),
              if (status == 'AWAITING_OWNER' && !view.overdue && !item.suspendedByCase)
                item.enforced
                    ? 'Quá hạn hoặc bị từ chối, doanh nghiệp sẽ bị tạm đình chỉ.'
                    : 'Không nộp hoặc bị từ chối sẽ không bị tạm đình chỉ. Có thể nộp những giấy tờ bạn có, ít nhất 1 tệp.',
            ].join('\n'),
          ),
          if (view.platformUpdates.isNotEmpty)
            InlineAlert(title: 'Cập nhật từ hệ thống', message: view.platformUpdates.join('\n')),
          if (item.suspendedByCase && company.status == 'SUSPENDED')
            const InlineAlert(tone: AlertTone.danger, message: suspendedByRequestMessage),
        ] else ...[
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
