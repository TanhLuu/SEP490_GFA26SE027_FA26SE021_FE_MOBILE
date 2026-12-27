import '../../../app/theme/app_typography.dart';
import '../../../core/widgets/d_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/bloc/load_bloc.dart';
import '../../../core/widgets/protected_document_view.dart';
import '../../../core/widgets/record_widgets.dart';
import '../../../app/theme/app_spacing.dart';
import '../domain/assistant_document.dart';
import '../domain/assistant_repository.dart';

class AssistantDocumentPage extends StatelessWidget {
  const AssistantDocumentPage({
    super.key,
    required this.repository,
    required this.company,
    required this.tenant,
    required this.document,
  });
  final AssistantRepository repository;
  final String company, tenant;
  final AssistantDocument document;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: dWidgetTitleBar(
      Text(
        document.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.bodySemiBold,
      ),
    ),
    body: ProtectedDocumentView(
      child: BlocProvider(
        create: (_) =>
            LoadBloc(() => repository.documentContent(company, tenant, document.id))
              ..add(LoadRequested()),
        child: BlocBuilder<LoadBloc<AssistantDocumentContent>, LoadState<AssistantDocumentContent>>(
          builder: (context, state) {
            if (state.failure case final failure?) {
              return RecordError(
                failure: failure,
                reload: () =>
                    context.read<LoadBloc<AssistantDocumentContent>>().add(LoadRequested()),
              );
            }
            final content = state.data;
            if (content == null) return const Center(child: CircularProgressIndicator());
            final blocks = documentBlocks(content.text);
            return ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.screen),
              itemCount: blocks.length + 1,
              itemBuilder: (_, index) => index == 0
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.s3),
                      child: Text('Bản xem nội dung · Phiên bản ${content.sourceVersion}'),
                    )
                  : Text(blocks[index - 1]),
            );
          },
        ),
      ),
    ),
  );
}

/// Bound text layout per row without losing characters or splitting a UTF-16 surrogate pair.
List<String> documentBlocks(String text) {
  final blocks = <String>[];
  for (var start = 0; start < text.length;) {
    var end = (start + 4000).clamp(0, text.length);
    if (end < text.length &&
        text.codeUnitAt(end - 1) >= 0xD800 &&
        text.codeUnitAt(end - 1) <= 0xDBFF) {
      end--;
    }
    blocks.add(text.substring(start, end));
    start = end;
  }
  return blocks;
}
