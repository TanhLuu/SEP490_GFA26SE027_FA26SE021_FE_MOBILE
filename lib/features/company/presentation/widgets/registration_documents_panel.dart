part of 'business_registration_detail.dart';

class _RegistrationDocumentsPanel extends StatelessWidget {
  const _RegistrationDocumentsPanel({
    required this.state,
    required this.editing,
    required this.documentType,
    required this.onTypeChanged,
    required this.onUpload,
    required this.onDownload,
    required this.onDelete,
  });
  final BusinessRegistrationState state;
  final bool editing;
  final String? documentType;
  final ValueChanged<String?> onTypeChanged;
  final VoidCallback onUpload;
  final Future<void> Function(CompanyDocument) onDownload, onDelete;
  @override
  Widget build(BuildContext context) {
    final bloc = context.read<BusinessRegistrationBloc>();
    return RecordCard(
      title: 'Giấy tờ doanh nghiệp',
      children: [
        for (final (index, document) in state.documents.indexed)
          _RegistrationDocumentRow(
            document: document,
            index: index,
            state: state,
            download: onDownload,
            deleteDocument: onDelete,
          ),
        if (state.documents.isEmpty) const Text('Chưa có giấy tờ.'),
        if (state.editable) ...[
          const Text(
            'Hồ sơ gồm tối đa ${RegistrationDocumentPolicy.maxFiles} tệp, tổng 50 MB, mỗi loại tối đa ${RegistrationDocumentPolicy.maxFilesPerType} tệp. Tệp giữ lại từ lần trước vẫn được tính. PDF, PNG hoặc JPEG; tối đa ${RegistrationDocumentPolicy.maxBytes ~/ (1024 * 1024)} MB mỗi tệp. PDF tối đa 200 trang, ảnh tối đa 20 triệu điểm ảnh.',
          ),
          Text(
            'Đang có ${state.documents.length}/${RegistrationDocumentPolicy.maxFiles} tệp · Còn chỗ cho ${state.remainingFiles} tệp.',
          ),
          if (state.documentTypes.isEmpty)
            const Text('Hiện không có loại giấy tờ đang sử dụng để tải tệp.')
          else ...[
            const SizedBox(height: AppSpacing.s3),
            Text(
              state.documentTypes.any((x) => x.isRequired == true)
                  ? 'Giấy tờ bắt buộc · Còn thiếu ${state.missingDocumentTypes.length} loại'
                  : 'Hiện không có loại giấy tờ bắt buộc. Bạn có thể nộp hồ sơ.',
            ),
            for (final type in state.documentTypes.where((x) => x.isRequired == true))
              RegistrationDocumentTypeStatus(type: type, state: state),
            if (!state.documentsComplete)
              const Text('Cần tải đủ từng loại giấy tờ bắt buộc trước khi nộp hồ sơ.'),
            const SizedBox(height: AppSpacing.s3),
            if (state.availableDocumentTypes.isEmpty)
              const Text('Đã đạt giới hạn. Gỡ tệp cần thay trước khi tải tệp mới.')
            else ...[
              DropdownButtonFormField<String>(
                itemHeight: null,
                isDense: MediaQuery.textScalerOf(context).scale(14) <= 18,
                key: ValueKey(
                  state.availableDocumentTypes.any((x) => x.code == documentType)
                      ? documentType
                      : state.availableDocumentTypes.first.code,
                ),
                initialValue: state.availableDocumentTypes.any((x) => x.code == documentType)
                    ? documentType
                    : state.availableDocumentTypes.first.code,
                decoration: const InputDecoration(labelText: 'Loại giấy tờ'),
                items: [
                  for (final type in state.availableDocumentTypes)
                    DropdownMenuItem(
                      value: type.code,
                      child: Text(
                        '${type.name}${type.isRequired == true ? ' (bắt buộc)' : ''}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                isExpanded: true,
                onChanged: state.writable ? onTypeChanged : null,
              ),
              _TypeGuidance(state: state, documentType: documentType),
              OutlinedButton(
                onPressed: state.writable ? onUpload : null,
                child: const Text('Chọn tệp để tải lên'),
              ),
            ],
          ],
          FilledButton(
            onPressed: state.writable && !editing && state.documentsComplete
                ? () => bloc.ask(BusinessRegistrationSubmitted())
                : null,
            child: Text(state.registration.status == 'DRAFT' ? 'Nộp hồ sơ' : 'Nộp lại hồ sơ'),
          ),
        ],
      ],
    );
  }
}

/// The selected type's guidance and how many files it already has.
class _TypeGuidance extends StatelessWidget {
  const _TypeGuidance({required this.state, required this.documentType});
  final BusinessRegistrationState state;
  final String? documentType;
  @override
  Widget build(BuildContext context) {
    final types = state.availableDocumentTypes;
    final type = types.firstWhere((x) => x.code == documentType, orElse: () => types.first);
    final uploaded = state.countFor(type.code);
    return Text(
      [
        if (type.description.isNotEmpty) type.description,
        'Đã tải $uploaded/${RegistrationDocumentPolicy.maxFilesPerType} tệp cho loại này.',
      ].join(' · '),
      style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
    );
  }
}
