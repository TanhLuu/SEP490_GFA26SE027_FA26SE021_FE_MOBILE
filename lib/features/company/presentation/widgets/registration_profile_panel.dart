part of 'business_registration_detail.dart';

class _RegistrationProfilePanel extends StatelessWidget {
  const _RegistrationProfilePanel({
    required this.state,
    required this.editing,
    required this.onToggle,
    required this.onCancel,
  });
  final BusinessRegistrationState state;
  final bool editing;
  final VoidCallback onToggle, onCancel;
  @override
  Widget build(BuildContext context) {
    final bloc = context.read<BusinessRegistrationBloc>();
    // Approved while this page is open, it opens the app for the new owner; it shows nothing when the
    // access was already there.
    final progress = RegistrationApprovalProgress(
      key: const ValueKey('approval-progress'),
      status: state.registration.status,
      companyId: state.company.companyId,
      repository: context.read<CompanyRepository>(),
      busy: state.loading || state.busy,
      reload: () => bloc.ask(BusinessRegistrationLoadRequested()),
    );
    final approved = state.registration.status == 'APPROVED';
    if (approved) {
      final company = state.company;
      return RecordCard(
        title: 'Thông tin đã duyệt',
        children: [
          progress,
          _CompactFact('Tên pháp lý', company.legalName),
          _CompactFact('Mã số thuế', company.taxId),
          if (company.foundedDate.isNotEmpty)
            _CompactFact('Ngày thành lập', displayValue(company.foundedDate)),
          _CompactFact('Ngày duyệt', displayValue(state.registration.reviewedAt), last: true),
          const SizedBox(height: 8),
          Text(
            'Liên hệ, địa chỉ và giới thiệu đang dùng xem ở Doanh nghiệp › Hồ sơ doanh nghiệp. '
            'Muốn đổi thông tin đã duyệt, dùng Xác minh & thay đổi thông tin.',
            style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
          ),
        ],
      );
    }
    return RecordCard(
      title: 'Thông tin hồ sơ',
      children: [
        RecordFacts(
          row: state.company.formValues(),
          fields: {for (final field in registrationFields) field.key: field.label},
        ),
        RecordFacts(
          row: state.registration.displayValues(),
          fields: {
            'decisionReason': state.registration.cancelled ? 'Lý do hủy' : 'Lý do xét duyệt',
            'submittedAt': 'Ngày nộp',
          },
        ),
        if (state.registration.status == 'NEED_MORE_INFO')
          const Text(
            'Sửa thông tin hoặc bổ sung giấy tờ rồi nộp lại chính hồ sơ này. Không cần tạo doanh nghiệp mới.',
          ),
        if (state.registration.status == 'SUBMITTED') progress,
        if (state.editable)
          OutlinedButton(
            onPressed: state.writable ? onToggle : null,
            child: Text(editing ? 'Đóng chỉnh sửa' : 'Sửa hồ sơ / bổ sung'),
          ),
        if (state.registration.cancelled)
          Text(
            state.registration.decisionReason.isEmpty
                ? 'Bạn đã hủy hồ sơ này. Hồ sơ chỉ còn để xem lại.'
                : 'Quản trị nền tảng đã hủy hồ sơ này. Hồ sơ chỉ còn để xem lại; bạn có thể tạo hồ sơ mới.',
          ),
        if (state.registration.cancellable)
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.dangerAction),
            onPressed: state.writable ? onCancel : null,
            child: const Text('Hủy hồ sơ'),
          ),
      ],
    );
  }
}

/// Label on the left, value on the right: one line per fact instead of two.
class _CompactFact extends StatelessWidget {
  const _CompactFact(this.label, this.value, {this.last = false});
  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: last ? null : Border(bottom: BorderSide(color: AppColors.border)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: AppTypography.caption.copyWith(color: AppColors.textMuted)),
          ),
          Expanded(
            child: SelectableText(
              value.isEmpty ? '—' : value,
              textAlign: TextAlign.right,
              style: AppTypography.bodySemiBold,
            ),
          ),
        ],
      ),
    ),
  );
}
