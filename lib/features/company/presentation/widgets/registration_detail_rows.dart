part of 'business_registration_detail.dart';

class _RegistrationReviewHistory extends StatelessWidget {
  const _RegistrationReviewHistory({required this.state});

  final BusinessRegistrationState state;

  @override
  Widget build(BuildContext context) {
    return RecordCard(
      title: 'Lịch sử xét duyệt',
      children: [
        if (state.history.isEmpty) const Text('Chưa có lịch sử xét duyệt.'),
        for (final (index, entry) in state.history.indexed)
          DListRow(
            title: statusLabel(entry.toStatus),
            subtitle: [
              entry.reason,
              displayValue(entry.changedAt),
            ].where((s) => s.isNotEmpty).join(' · '),
            last: index == state.history.length - 1,
          ),
      ],
    );
  }
}

class _RegistrationDocumentRow extends StatelessWidget {
  const _RegistrationDocumentRow({
    required this.document,
    required this.index,
    required this.state,
    required this.download,
    required this.deleteDocument,
  });

  final CompanyDocument document;
  final int index;
  final BusinessRegistrationState state;
  final Future<void> Function(CompanyDocument) download;
  final Future<void> Function(CompanyDocument) deleteDocument;

  @override
  Widget build(BuildContext context) {
    return DListRow(
      leading: Icon(Icons.description_outlined, color: AppColors.textSecondary),
      title: document.documentTypeName.isEmpty ? 'Giấy tờ doanh nghiệp' : document.documentTypeName,
      subtitle: document.fileName,
      last: index == state.documents.length - 1,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Tải ${document.fileName}',
            onPressed: state.busy ? null : () => download(document),
            icon: Icon(Icons.download_rounded, color: AppColors.link),
          ),
          if (state.editable)
            IconButton(
              tooltip: 'Xóa tệp ${document.fileName}',
              onPressed: state.writable ? () => deleteDocument(document) : null,
              icon: Icon(Icons.delete_outline_rounded, color: AppColors.dangerAction),
            ),
        ],
      ),
    );
  }
}

extension _RegistrationDownload on _RegistrationDetailState {
  Future<void> download(CompanyDocument document) async {
    try {
      final bloc = context.read<BusinessRegistrationBloc>();
      final bytes = await bloc.ask(BusinessRegistrationDownloadRequested(document.documentId));
      await FilePicker.saveFile(
        fileName: document.fileName.split(RegExp(r'[/\\]')).last,
        bytes: bytes,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Không tải được giấy tờ. Vui lòng thử lại.')));
      }
    }
  }
}
