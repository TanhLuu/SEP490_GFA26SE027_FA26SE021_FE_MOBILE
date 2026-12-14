part of 'verification_case_card.dart';

class _CaseDocumentRow extends StatelessWidget {
  const _CaseDocumentRow({
    required this.doc,
    required this.openingDocument,
    required this.index,
    required this.documents,
    required this.awaiting,
    required this.state,
    required this.bloc,
    required this.view,
    required this.viewDocument,
  });

  final CompanyDocument doc;
  final bool openingDocument;
  final int index;
  final List<CompanyDocument> documents;
  final bool awaiting;
  final VerificationState state;
  final VerificationBloc bloc;
  final VerificationCaseView view;
  final Future<void> Function(CompanyDocument) viewDocument;

  @override
  Widget build(BuildContext context) {
    return DListRow(
      leading: Icon(Icons.description_outlined, color: AppColors.textSecondary),
      title: doc.fileName,
      onTap: openingDocument ? null : () => viewDocument(doc),
      last: index == documents.length - 1,
      subtitle:
          '${doc.documentTypeName}${doc.submitted == true ? ' · Đã nộp' : ''} · ${openingDocument ? 'Đang mở…' : 'Chạm để xem ảnh hoặc lưu tệp'}',
      trailing: awaiting
          ? IconButton(
              tooltip: 'Xóa giấy tờ',
              icon: const Icon(Icons.delete_outline),
              onPressed: state.writable
                  ? () async {
                      if (await showConfirmSheet(
                        context,
                        title: 'Xóa giấy tờ',
                        message: doc.submitted == true
                            ? 'Gỡ "${doc.fileName}" khỏi hồ sơ? Tệp đã nộp vẫn được giữ để nền tảng xem lại lần nộp trước.'
                            : 'Xóa "${doc.fileName}" khỏi hồ sơ?',
                        confirmLabel: 'Xóa tệp',
                      )) {
                        await bloc.ask(VerificationDeleteDocumentRequested(view, doc.documentId));
                      }
                    }
                  : null,
            )
          : null,
    );
  }
}
