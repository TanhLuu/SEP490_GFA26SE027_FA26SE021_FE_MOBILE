import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/bloc/bloc_reply.dart';
import 'bloc/assistant_bloc.dart';
import 'assistant_document_picker.dart';
import 'assistant_document_page.dart';

class AssistantDocumentControl extends StatelessWidget {
  const AssistantDocumentControl({super.key, required this.state});
  final AssistantState state;
  Future<void> _choose(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final bloc = context.read<AssistantBloc>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => AssistantDocumentPicker(
        documents: state.documents,
        selected: state.selectedDocumentIds,
        apply: (ids) => bloc.ask(AssistantDocumentsSelected(ids)),
        onView: (document) => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => AssistantDocumentPage(
              repository: bloc.repository,
              company: bloc.company,
              tenant: bloc.tenant,
              document: document,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canChange = !state.busy && !state.uncertain && !state.checkingAccess;
    final label = state.selectedDocumentIds == null
        ? 'Tất cả tài liệu (${state.documents.length})'
        : 'Đã chọn ${state.selectedDocumentIds!.length}/${state.documents.length} tài liệu';
    final stopped = state.documentsFailure?.standing ?? false;
    final notice = stopped
        ? null
        : state.documentsFailure != null
        ? 'Chưa tải được tài liệu. Vui lòng tải lại.'
        : state.documentsReady && state.documents.isEmpty
        ? 'Hiệp hội chưa có tài liệu đang hoạt động.'
        : state.documentsReady && !state.documentSelectionUsable
        ? 'Tài liệu đã chọn không còn khả dụng. Vui lòng chọn lại.'
        : state.uncertain
        ? 'Kiểm tra lại câu hỏi đang chờ trước khi đổi tài liệu.'
        : null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  key: const ValueKey('assistant-choose-documents'),
                  onPressed:
                      canChange &&
                          state.documentsReady &&
                          state.documentsFailure == null &&
                          state.documents.isNotEmpty
                      ? () => _choose(context)
                      : null,
                  icon: const Icon(Icons.folder_open_outlined),
                  label: Text(state.checkingAccess ? 'Đang tải tài liệu…' : label),
                ),
              ),
              IconButton(
                tooltip: 'Tải lại tài liệu',
                onPressed: canChange
                    ? () => context.read<AssistantBloc>().add(AssistantLoadAccessRequested())
                    : null,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          if (state.selectedDocumentIds != null)
            Text(
              state.documents
                  .where((d) => state.selectedDocumentIds!.contains(d.id))
                  .map((d) => d.title)
                  .join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption,
            ),
          if (notice != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s2),
              child: Text(notice, style: AppTypography.caption),
            ),
        ],
      ),
    );
  }
}
