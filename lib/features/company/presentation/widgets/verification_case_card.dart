import '../../domain/verification_case_view.dart';

import '../../domain/company_document.dart';

import '../../domain/company_record.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';

import '../../../../core/error/app_failure.dart';

import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/d_list.dart';
import '../../../../core/widgets/inline_alert.dart';

import '../../../../core/widgets/record_widgets.dart';

import '../../domain/registration_document_policy.dart';

import '../bloc/verification_bloc.dart';
import '../company_fields.dart';
import '../document_file_picker.dart';
import '../pages/verification_page_helpers.dart';
import 'verification_case_actions.dart';
part 'case_document_row.dart';
part 'case_decision.dart';
part 'case_upload_fields.dart';
part 'case_history.dart';

class VerificationCaseCard extends StatefulWidget {
  const VerificationCaseCard({
    super.key,
    required this.view,
    required this.company,
    required this.onEdit,
  });
  final VerificationCaseView view;
  final CompanyRecord company;
  final VoidCallback onEdit;
  @override
  State<VerificationCaseCard> createState() => _CaseCardState();
}

class _CaseCardState extends State<VerificationCaseCard> {
  String? documentType;
  bool _openingDocument = false;

  Future<void> _viewDocument(CompanyDocument document) async {
    if (_openingDocument) return;
    setState(() => _openingDocument = true);
    try {
      final bloc = context.read<VerificationBloc>();
      final bytes = await bloc.ask(VerificationDocumentRequested(widget.view, document.documentId));
      if (!mounted) return;
      final type = document.contentType;
      if (type.startsWith('image/')) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => Dialog(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: InteractiveViewer(child: Image.memory(bytes))),
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Đóng'),
                ),
              ],
            ),
          ),
        );
      } else {
        await FilePicker.saveFile(
          fileName: document.fileName.split(RegExp(r'[/\\]')).last,
          bytes: bytes,
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Không mở được giấy tờ. Vui lòng thử lại.')));
      }
    } finally {
      if (mounted) setState(() => _openingDocument = false);
    }
  }

  Future<void> _upload() async {
    final bloc = context.read<VerificationBloc>();
    final type = documentType;
    if (type == null) return;
    try {
      final picked = await pickDocumentFiles(roomInRound(widget.view, type));
      if (picked.files.isEmpty || !mounted) return;
      var view = widget.view;
      var uploaded = 0;
      for (final (name, bytes) in picked.files) {
        if (!await bloc.ask(VerificationUploadRequested(view, type, name, bytes))) return;
        uploaded++;
        // Each upload advances the case version; continue from the reloaded case.
        final fresh = bloc.state.cases.where((x) => x.record.caseId == view.record.caseId);
        if (!mounted || fresh.isEmpty) return;
        view = fresh.first;
      }
      if (picked.skipped > 0 && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(skippedDocumentsMessage(uploaded, picked.skipped))));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is AppFailure
                  ? verificationFailure(error)
                  : 'Không đọc được tệp. Vui lòng chọn lại.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<VerificationBloc>().state;
    final bloc = context.read<VerificationBloc>();
    final view = widget.view;
    final item = caseOf(view);
    final kind = caseKind(view);
    final status = caseStatus(view);
    final awaiting = status == 'AWAITING_OWNER';
    final documents = view.documents;
    final uploadable = view.uploadableDocuments
        .where((type) => roomInRound(view, type.code) > 0)
        .toList();
    final requested = view.requestedDocuments;
    final history = view.history;
    final selected = uploadable.any((x) => x.code == documentType)
        ? documentType
        : (uploadable.isEmpty ? null : uploadable.first.code);
    if (selected != documentType) documentType = selected;
    return RecordCard(
      title: verificationKindLabels[kind] ?? '',
      status: verificationStatusLabels[status],
      statusTone: verificationStatusTones[status],
      children: [
        if (view.overdue == true) const StatusBadge(label: 'Quá hạn nộp', tone: StatusTone.danger),
        _CaseDecision(view: view, company: widget.company),
        if (requested.isNotEmpty) ...[
          const Text('Giấy tờ được yêu cầu:'),
          for (final doc in requested) Text('• ${doc.name}'),
        ],
        const SizedBox(height: AppSpacing.s2),
        if (documents.isEmpty) const Text('Chưa có giấy tờ.'),
        for (final (index, doc) in documents.indexed)
          _CaseDocumentRow(
            doc: doc,
            openingDocument: _openingDocument,
            index: index,
            documents: documents,
            awaiting: awaiting,
            state: state,
            bloc: bloc,
            view: view,
            viewDocument: _viewDocument,
          ),
        if (awaiting)
          const Text(
            'Mỗi loại giấy tờ tối đa ${RegistrationDocumentPolicy.maxFilesPerType} tệp trong hồ sơ (ví dụ 2 mặt CCCD, các trang giấy phép), cả hồ sơ tối đa 20 tệp. Có thể xóa hoặc thay cả tệp đã nộp; nền tảng vẫn xem được lần nộp trước.',
          ),
        if (awaiting && uploadable.isNotEmpty)
          _CaseUploadFields(
            view: view,
            selected: selected,
            writable: state.writable,
            onChanged: (value) => setState(() => documentType = value),
            onUpload: _upload,
          ),
        VerificationCaseActions(
          awaiting: awaiting,
          state: state,
          bloc: bloc,
          view: view,
          kind: kind,
          item: item,
          onEdit: widget.onEdit,
          status: status,
        ),
        if (history.isNotEmpty) _CaseHistory(view: view),
      ],
    );
  }
}

/// Files of [type] currently in the dossier.
int filesOfType(VerificationCaseView view, String type) =>
    view.documents.where((doc) => doc.documentType == type).length;

/// Files of [type] that can still be added: 5 per type and 20 in the whole dossier, counting current files.
int roomInRound(VerificationCaseView view, String type) {
  final total = (RegistrationDocumentPolicy.maxFiles - view.documents.length).clamp(
    0,
    RegistrationDocumentPolicy.maxFiles,
  );
  return (RegistrationDocumentPolicy.maxFilesPerType - filesOfType(view, type)).clamp(0, total);
}
