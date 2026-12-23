import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/widgets/d_list.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/status_tone.dart';
import '../../domain/company_documents.dart';
import '../../domain/registration_document_policy.dart';
import '../bloc/verification_bloc.dart';
import '../document_file_picker.dart';
import '../pages/verification_page_helpers.dart';
import 'company_document_viewer.dart';
import 'verification_case_card.dart' show roomInRound;

/// Every document type of the company. Optional ones can be added at any time; nothing is created until the first file
/// is uploaded.
class CompanyDocumentsSection extends StatelessWidget {
  const CompanyDocumentsSection({super.key});

  Future<void> _add(BuildContext context, CompanyDocumentItem item) async {
    final bloc = context.read<VerificationBloc>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final draft = bloc.state.selfDraft;
      final picked = await pickDocumentFiles(
        draft == null ? RegistrationDocumentPolicy.maxFilesPerType : roomInRound(draft, item.code),
      );
      // Every file goes to the same case: the one open when the owner chose, or the one the first file opens.
      var caseId = draft?.record.caseId;
      var uploaded = 0;
      var replaced = false;
      for (final (name, bytes) in picked.files) {
        if (caseId == null) {
          caseId = await bloc.ask(VerificationSelfSubmissionStarted(item.code, name, bytes));
          if (caseId == null) break;
        } else {
          // Each upload advances the version, so continue from the reloaded case. Cancelled or replaced on another
          // device meanwhile: the other files must not start or join another case.
          final current = bloc.state.selfDraft;
          if (current == null || current.record.caseId != caseId) {
            replaced = true;
            break;
          }
          if (!await bloc.ask(VerificationUploadRequested(current, item.code, name, bytes))) break;
        }
        uploaded++;
      }
      final total = picked.files.length;
      if (uploaded < total) {
        if (replaced || uploaded > 0) {
          messenger.showSnackBar(
            SnackBar(content: Text(partialUploadMessage(uploaded, total, replaced: replaced))),
          );
        }
      } else if (picked.skipped > 0) {
        messenger.showSnackBar(
          SnackBar(content: Text(skippedDocumentsMessage(uploaded, picked.skipped))),
        );
      } else if (uploaded > 0) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Đã tải tệp. Bấm “Nộp hồ sơ” ở phía trên để gửi duyệt.')),
        );
      }
    } catch (error) {
      messenger.showSnackBar(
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

  Future<void> _view(BuildContext context, CompanyDocumentItem item) async {
    final bloc = context.read<VerificationBloc>();
    final file = item.approvedFiles.length == 1
        ? item.approvedFiles.single
        : await showModalBottomSheet<CompanyDocumentFile>(
            context: context,
            builder: (sheet) => SafeArea(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final file in item.approvedFiles)
                    ListTile(
                      title: Text(file.fileName),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.pop(sheet, file),
                    ),
                ],
              ),
            ),
          );
    if (file == null || !context.mounted) return;
    await openCompanyDocument(
      context,
      load: () => bloc.ask(VerificationApprovedFileRequested(file)),
      fileName: file.fileName,
      contentType: file.contentType,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<VerificationBloc>().state;
    final documents = state.documents;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DHeading('Giấy tờ của doanh nghiệp', top: 20),
        if (documents == null)
          state.documentsFailed
              ? InlineAlert(
                  tone: AlertTone.danger,
                  message: 'Chưa tải được danh sách giấy tờ.',
                  action: TextButton(
                    onPressed: state.busy || state.loading
                        ? null
                        : () => context.read<VerificationBloc>().add(VerificationLoadRequested()),
                    child: const Text('Thử lại'),
                  ),
                )
              : const Text('Đang tải danh sách giấy tờ…')
        else if (documents.items.isEmpty)
          const Text('Nền tảng chưa có loại giấy tờ nào cho doanh nghiệp.')
        else ...[
          Text(
            'Giấy tờ không bắt buộc có thể tự bổ sung bất cứ lúc nào, không ảnh hưởng đến hoạt động của doanh nghiệp. Sau khi tải tệp đầu tiên, bạn có 14 ngày để nộp.',
            style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
          ),
          if (documents.blockedReason.isNotEmpty &&
              documents.items.any((item) => !item.required)) ...[
            const SizedBox(height: AppSpacing.s2),
            InlineAlert(
              message:
                  selfSubmissionBlocks[documents.blockedReason] ??
                  'Hiện chưa thể tự bổ sung giấy tờ.',
            ),
          ],
          for (final item in documents.items)
            _DocumentRow(
              item: item,
              onAdd: item.canAdd && state.writable ? () => _add(context, item) : null,
              onView: () => _view(context, item),
            ),
        ],
      ],
    );
  }
}

class _DocumentRow extends StatelessWidget {
  const _DocumentRow({required this.item, required this.onAdd, required this.onView});
  final CompanyDocumentItem item;
  final VoidCallback? onAdd;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final progress = documentProgressLabels[item.progress];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(item.name, style: AppTypography.bodySemiBold)),
              const SizedBox(width: 8),
              StatusBadge(
                label: item.approved ? 'Đã duyệt' : (progress ?? 'Chưa cung cấp'),
                tone: item.approved
                    ? StatusTone.success
                    : switch (item.progress) {
                        'IN_REVIEW' => StatusTone.info,
                        'REQUESTED' || 'NEEDS_MORE' => StatusTone.warning,
                        _ => StatusTone.neutral,
                      },
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            [
              item.required ? 'Bắt buộc' : 'Không bắt buộc',
              if (item.approved && progress != null) 'Bản mới: ${progress.toLowerCase()}',
            ].join(' · '),
            style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
          ),
          if (item.approvedFiles.isNotEmpty || item.canAdd)
            Wrap(
              spacing: AppSpacing.s2,
              children: [
                if (item.approvedFiles.isNotEmpty)
                  TextButton(onPressed: onView, child: const Text('Xem')),
                if (item.canAdd)
                  OutlinedButton(
                    onPressed: onAdd,
                    child: Text(item.approved ? 'Nộp bản mới' : 'Bổ sung'),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
