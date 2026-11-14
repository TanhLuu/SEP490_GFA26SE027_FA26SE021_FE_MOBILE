part of 'verification_case_card.dart';

class _CaseCardContent extends StatelessWidget {
  const _CaseCardContent({
    required this.doc,
    required this.openingDocument,
    required this.index,
    required this.documents,
    required this.awaiting,
    required this.state,
    required this.cubit,
    required this.view,
    required this.viewDocument,
  });

  final CompanyDocument doc;
  final bool openingDocument;
  final int index;
  final List<CompanyDocument> documents;
  final bool awaiting;
  final VerificationState state;
  final VerificationCubit cubit;
  final VerificationCaseView view;

  final Future<void> Function(CompanyDocument) viewDocument;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final doc = this.doc;
    final openingDocument = this.openingDocument;
    final index = this.index;
    final documents = this.documents;
    final awaiting = this.awaiting;
    final state = this.state;
    final cubit = this.cubit;
    final view = this.view;
    final viewDocument = this.viewDocument;
    return DListRow(
      leading: Icon(Icons.description_outlined, color: AppColors.textSecondary),
      title: doc.fileName,
      onTap: openingDocument ? null : () => viewDocument(doc),
      last: index == documents.length - 1,
      subtitle:
          '${doc.documentTypeName}${doc.submitted == true ? ' · Đã nộp' : ''} · ${openingDocument ? 'Đang mở…' : 'Chạm để xem ảnh hoặc lưu tệp'}',
      trailing: awaiting && doc.submitted != true
          ? IconButton(
              tooltip: 'Xóa giấy tờ',
              icon: const Icon(Icons.delete_outline),
              onPressed: state.writable
                  ? () async {
                      if (await showConfirmSheet(
                        context,
                        title: 'Xóa giấy tờ',
                        message: 'Xóa "${doc.fileName}" khỏi hồ sơ?',
                        confirmLabel: 'Xóa tệp',
                      )) {
                        await cubit.deleteDocument(view, doc.documentId);
                      }
                    }
                  : null,
            )
          : null,
    );
  }
}
