import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import '../workflow_messages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/widgets/record_form.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../data/membership_repository.dart';
import '../bloc/membership_cubits.dart';
import 'membership_page.dart';

class ApplicationPage extends StatelessWidget {
  const ApplicationPage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        ApplicationCubit(context.read<MembershipRepository>(), ownerCompanyId(context), id)..load(),
    child: const _ApplicationView(),
  );
}

class _ApplicationView extends StatelessWidget {
  const _ApplicationView();
  @override
  Widget build(BuildContext context) => BlocBuilder<ApplicationCubit, ApplicationState>(
    builder: (context, state) {
      final cubit = context.read<ApplicationCubit>();
      return Scaffold(
        appBar: AppBar(
          title: const Text('Hồ sơ hội viên'),
          actions: [
            IconButton(
              tooltip: 'Tải lại',
              onPressed: state.busy ? null : cubit.load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            if (state.loading || state.busy) const LinearProgressIndicator(),
            if (state.failure != null)
              RecordError(
                failure: state.failure!,
                reload: cubit.load,
                message: workflowFailure(state.failure!),
              ),
            if (state.view != null) ...[
              RecordCard(
                title: 'Hồ sơ ${cubit.id}',
                status: textOf(state.application, 'status'),
                children: [
                  RecordFacts(
                    row: state.application,
                    fields: const {
                      'tenantId': 'Hiệp hội',
                      'requestedTierId': 'Hạng yêu cầu',
                      'decisionReason': 'Lý do xét duyệt',
                      'submittedAt': 'Ngày gửi',
                      'reviewedAt': 'Ngày duyệt',
                    },
                  ),
                  if (state.application['status'] == 'APPROVED')
                    const Text(
                      'Hồ sơ đã duyệt. Xem Hội viên để biết trạng thái có hiệu lực và phí cần thanh toán.',
                    ),
                  if (state.editable)
                    OutlinedButton(
                      onPressed: () async {
                        final options = await showRecordForm(
                          context,
                          title: 'Hạng mong muốn',
                          fields: const [
                            RecordField(
                              'requestedTierId',
                              'Mã hạng (bỏ trống để hiệp hội xét)',
                              kind: FieldKind.reference,
                            ),
                          ],
                          initial: state.application,
                        );
                        if (options != null) {
                          await cubit.tier(options['requestedTierId'] as String?);
                        }
                      },
                      child: const Text('Sửa hạng yêu cầu'),
                    ),
                ],
              ),
              for (final requirement in jsonRows(state.view!['requirements']))
                _RequirementCard(row: requirement, state: state),
              const Text('Tải tài liệu PDF, PNG hoặc JPEG; tối đa 10 MB.'),
              for (final document in jsonRows(state.view!['documents']))
                RecordCard(
                  title: textOf(document, 'fileName'),
                  children: [
                    TextButton(
                      onPressed: state.busy ? null : () => _download(context, document),
                      child: const Text('Tải xuống'),
                    ),
                    RecordFacts(row: document, fields: const {'documentType': 'Loại'}),
                    if (state.editable)
                      TextButton(
                        onPressed: () => _document(context, state, document),
                        child: const Text('Thay thế tài liệu'),
                      ),
                  ],
                ),
              if (state.editable)
                TextButton(
                  onPressed: () => _document(context, state, null),
                  child: const Text('Tải tài liệu lên'),
                ),
              for (final request in jsonRows(state.view!['informationRequests']))
                _InformationCard(row: request, state: state),
              if (state.editable)
                FilledButton(
                  onPressed: state.canSubmit ? cubit.submit : null,
                  child: Text(
                    state.application['status'] == 'NEED_MORE_INFO'
                        ? 'Gửi lại hồ sơ'
                        : 'Gửi xét duyệt',
                  ),
                ),
              if (state.editable && !state.canSubmit)
                const Text(
                  'Hoàn thiện yêu cầu bắt buộc và phản hồi thông tin bổ sung trước khi gửi.',
                ),
            ],
          ],
        ),
      );
    },
  );
}

Future<void> _document(BuildContext context, ApplicationState state, Json? document) async {
  final cubit = context.read<ApplicationCubit>();
  final choices = {
    for (final r in jsonRows(
      state.view!['requirements'],
    ).where((r) => r['requirementTypeSnapshot'] == 'DOCUMENT'))
      textOf(r, 'applicationRequirementId'): textOf(r, 'requirementNameSnapshot'),
  };
  final fields = await showRecordForm(
    context,
    title: 'Tài liệu hồ sơ',
    fields: [
      RecordField('applicationRequirementId', 'Yêu cầu tài liệu', options: choices),
      const RecordField('documentType', 'Loại tài liệu', required: true, maxLength: 80),
    ],
    initial: document ?? {'documentType': 'EVIDENCE'},
  );
  if (fields == null || !context.mounted) return;
  try {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
    );
    if (file == null) return;
    final length = await file.length();
    if (length == null || length <= 0 || length > 10 * 1024 * 1024) {
      throw StateError('size');
    }
    final builder = BytesBuilder(copy: false);
    await for (final chunk in file.readAsByteStream()) {
      if (builder.length + chunk.length > 10 * 1024 * 1024) throw StateError('size');
      builder.add(chunk);
    }
    final extension = file.name.split('.').last.toLowerCase();
    final mime = switch (extension) {
      'pdf' => 'application/pdf',
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      _ => throw StateError('type'),
    };
    await cubit.document(
      document == null ? null : textOf(document, 'documentId'),
      fields,
      builder.takeBytes(),
      file.name,
      mime,
    );
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không đọc được tệp. Chọn PDF, PNG hoặc JPEG từ 1 byte đến 10 MB.'),
        ),
      );
    }
  }
}

Future<void> _download(BuildContext context, Json document) async {
  final cubit = context.read<ApplicationCubit>();
  try {
    final bytes = await cubit.repository.downloadDocument(cubit.id, textOf(document, 'documentId'));
    await FilePicker.saveFile(
      fileName: textOf(document, 'fileName').split(RegExp(r'[/\\]')).last,
      bytes: bytes,
    );
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không tải được tài liệu. Kiểm tra quyền truy cập hoặc thử lại.'),
        ),
      );
    }
  }
}

class _RequirementCard extends StatelessWidget {
  const _RequirementCard({required this.row, required this.state});
  final Json row;
  final ApplicationState state;
  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ApplicationCubit>();
    return RecordCard(
      title: textOf(row, 'requirementNameSnapshot'),
      subtitle: row['isRequiredSnapshot'] == true ? 'Bắt buộc' : 'Tùy chọn',
      children: [
        if (row['requirementTypeSnapshot'] == 'INFORMATION') ...[
          Text(textOf(row, 'responseText').isEmpty ? 'Chưa trả lời' : textOf(row, 'responseText')),
          if (state.editable)
            TextButton(
              onPressed: () async {
                final fields = await showRecordForm(
                  context,
                  title: textOf(row, 'requirementNameSnapshot'),
                  fields: const [
                    RecordField(
                      'responseText',
                      'Câu trả lời',
                      kind: FieldKind.multiline,
                      maxLength: 4000,
                    ),
                  ],
                  initial: row,
                );
                if (fields != null) {
                  await cubit.answer(
                    textOf(row, 'applicationRequirementId'),
                    fields['responseText'] as String?,
                  );
                }
              },
              child: const Text('Trả lời'),
            ),
        ] else
          Text(
            jsonRows(
                  state.view!['documents'],
                ).any((d) => d['applicationRequirementId'] == row['applicationRequirementId'])
                ? 'Đã tải tài liệu'
                : 'Cần tải tài liệu',
          ),
      ],
    );
  }
}

class _InformationCard extends StatelessWidget {
  const _InformationCard({required this.row, required this.state});
  final Json row;
  final ApplicationState state;
  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ApplicationCubit>();
    return RecordCard(
      title: 'Yêu cầu bổ sung',
      status: textOf(row, 'status'),
      children: [
        RecordFacts(
          row: row,
          fields: const {
            'message': 'Yêu cầu',
            'requestedAt': 'Ngày yêu cầu',
            'responseMessage': 'Phản hồi',
            'respondedAt': 'Ngày phản hồi',
          },
        ),
        if (state.editable && row['status'] == 'OPEN')
          FilledButton(
            onPressed: () async {
              final fields = await showRecordForm(
                context,
                title: 'Phản hồi bổ sung',
                fields: const [
                  RecordField(
                    'responseMessage',
                    'Phản hồi',
                    required: true,
                    maxLength: 4000,
                    kind: FieldKind.multiline,
                  ),
                ],
              );
              if (fields != null) {
                await cubit.respond(
                  textOf(row, 'informationRequestId'),
                  fields['responseMessage'] as String,
                );
              }
            },
            child: const Text('Phản hồi'),
          ),
      ],
    );
  }
}
