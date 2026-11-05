import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/auth/access_context.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/record_form.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../data/business_registration_repository.dart';
import '../../data/company_repository.dart';
import '../../data/verification_repository.dart';
import '../bloc/company_cubit.dart';
import '../bloc/verification_cubit.dart';
import '../company_fields.dart';

const verificationKindLabels = {
  'CHANGE_REQUEST': 'Yêu cầu thay đổi thông tin',
  'REVERIFICATION': 'Yêu cầu xác minh lại',
};
const verificationStatusLabels = {
  'AWAITING_OWNER': 'Chờ doanh nghiệp bổ sung',
  'SUBMITTED': 'Đã nộp, chờ duyệt',
  'UNDER_REVIEW': 'Đang xem xét',
  'APPROVED': 'Đã duyệt',
  'REJECTED': 'Không được duyệt',
  'CANCELLED': 'Đã hủy',
};
const _statusTones = {
  'AWAITING_OWNER': StatusTone.warning,
  'SUBMITTED': StatusTone.info,
  'UNDER_REVIEW': StatusTone.info,
  'APPROVED': StatusTone.success,
  'REJECTED': StatusTone.danger,
  'CANCELLED': StatusTone.neutral,
};
const _proposalKeys = {
  'legalName': 'proposedLegalName',
  'taxId': 'proposedTaxId',
  'displayName': 'proposedDisplayName',
  'email': 'proposedEmail',
  'phone': 'proposedPhone',
  'address': 'proposedAddress',
  'foundedDate': 'proposedFoundedDate',
};
const _historyLabels = {
  ...verifiedFieldLabels,
  'LEGAL_NAME': 'Tên pháp lý',
  'TAX_ID': 'Mã số thuế',
  'DISPLAY_NAME': 'Tên hiển thị',
  'EMAIL': 'Email doanh nghiệp',
  'PHONE': 'Số điện thoại doanh nghiệp',
  'ADDRESS': 'Địa chỉ doanh nghiệp',
  'FOUNDED_DATE': 'Ngày thành lập',
  'DESCRIPTION': 'Giới thiệu',
  'LOGO': 'Logo',
  'INDUSTRY': 'Ngành nghề',
  'PUBLIC_SETTINGS': 'Thông tin công khai',
};

String _historyValue(Json change, String key) {
  final value = textOf(change, key);
  if (value.isEmpty) return '—';
  if (change['field'] == 'PUBLIC_SETTINGS') {
    return value.split(',').map((field) => _historyLabels[field.trim()] ?? field.trim()).join(', ');
  }
  if (change['field'] == 'FOUNDED_DATE') {
    final date = DateTime.tryParse(value);
    if (date != null) {
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    }
  }
  return value;
}

const _failures = {
  'VERIFICATION_CASE_ALREADY_OPEN': 'Doanh nghiệp đang có một hồ sơ cùng loại chưa xử lý xong.',
  'VERIFICATION_CASE_NOT_EDITABLE': 'Hồ sơ đã được nộp hoặc đã đóng, không thể chỉnh sửa.',
  'INVALID_VERIFICATION_TRANSITION': 'Trạng thái hồ sơ vừa thay đổi. Hãy tải lại.',
  'CHANGE_REQUEST_EMPTY': 'Chưa có thông tin nào khác với hiện tại.',
  'LEGAL_CHANGE_DOCUMENT_REQUIRED':
      'Thay đổi tên pháp lý, mã số thuế hoặc ngày thành lập cần kèm giấy tờ chứng minh.',
  'REQUESTED_DOCUMENTS_MISSING': 'Chưa nộp đủ các loại giấy tờ được yêu cầu.',
  'VERIFICATION_SUPPLEMENT_REQUIRED': 'Hãy bổ sung giấy tờ hoặc thông tin trước khi nộp lại.',
  'DOCUMENT_ALREADY_SUBMITTED': 'Giấy tờ đã nộp để xét duyệt được giữ lại làm bằng chứng.',
  'DOCUMENT_TYPE_ALREADY_UPLOADED':
      'Loại giấy tờ này đã có 1 file trong lần nộp hiện tại. Xóa file mới trước khi tải lại.',
  'DOCUMENT_TYPE_NOT_REQUESTED': 'Chỉ nộp các loại giấy tờ được yêu cầu.',
  'DOCUMENT_LIMIT_REACHED': 'Mỗi hồ sơ được tải tối đa 20 tệp.',
  'COMPANY_TAX_ID_IN_USE': 'Mã số thuế đã được đăng ký trên hệ thống.',
  'COMPANY_NOT_ACTIVE': 'Doanh nghiệp đang bị đình chỉ nên chưa thể gửi yêu cầu thay đổi.',
  'CONCURRENCY_CONFLICT': 'Hồ sơ vừa được cập nhật. Hãy tải lại rồi thử lại.',
  'REGISTRATION_DOCUMENT_TYPE_INVALID': 'Chỉ nhận tệp PDF, PNG hoặc JPG.',
  'REGISTRATION_DOCUMENT_SIZE_INVALID': 'Tệp phải lớn hơn 0 và không quá 10 MB.',
};

String verificationFailure(AppFailure failure) =>
    _failures[failure.code] ?? 'Chưa thực hiện được thao tác. Vui lòng thử lại.';

String _date(Object? value) {
  final parsed = DateTime.tryParse('${value ?? ''}');
  if (parsed == null) return '—';
  final local = parsed.toUtc().add(const Duration(hours: 7));
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(local.hour)}:${two(local.minute)} ${two(local.day)}/${two(local.month)}/${local.year}';
}

/// Header notice on the company page while a reverification or change request is open.
class VerificationBanner extends StatelessWidget {
  const VerificationBanner({super.key, required this.state, required this.onOpen});
  final VerificationState state;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) {
    final reverification = state.openReverification;
    final change = state.open.where((view) => caseKind(view) == 'CHANGE_REQUEST').firstOrNull;
    if (reverification == null && change == null) return const SizedBox.shrink();
    final action = TextButton(onPressed: onOpen, child: const Text('Mở hồ sơ xác minh'));
    if (reverification != null) {
      final item = caseOf(reverification);
      final waiting = caseStatus(reverification) == 'AWAITING_OWNER';
      return InlineAlert(
        tone: reverification['overdue'] == true ? AlertTone.danger : AlertTone.warning,
        title: 'Yêu cầu xác minh lại',
        message: waiting
            ? 'Quản trị nền tảng yêu cầu nộp lại giấy tờ trước ${_date(item['dueAt'])}.'
            : 'Hồ sơ xác minh lại đã được nộp và đang chờ xem xét.',
        action: action,
      );
    }
    return InlineAlert(
      title: 'Yêu cầu thay đổi thông tin',
      message:
          '${verificationStatusLabels[caseStatus(change!)]}. Thông tin hiện tại được giữ nguyên cho đến khi được duyệt.',
      action: action,
    );
  }
}

class VerificationPage extends StatelessWidget {
  const VerificationPage({super.key});
  @override
  Widget build(BuildContext context) {
    final access = context.read<AuthBloc>().state.access;
    if (access is! ResolvedAccess ||
        access.role != SystemRole.businessOwner ||
        access.scopeType != 'COMPANY' ||
        access.scopeId == null) {
      return const Scaffold(body: Center(child: Text('Quyền chủ doanh nghiệp đang chờ xác minh.')));
    }
    final companyId = access.scopeId!;
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => CompanyCubit(context.read<CompanyRepository>(), companyId)..load(),
        ),
        BlocProvider(
          create: (_) =>
              VerificationCubit(context.read<VerificationRepository>(), companyId)..load(),
        ),
      ],
      child: const _VerificationView(),
    );
  }
}

class _VerificationView extends StatelessWidget {
  const _VerificationView();

  Future<void> _request(BuildContext context, Json company, {Json? editing}) async {
    final cubit = context.read<VerificationCubit>();
    final current = {for (final key in verifiedFieldLabels.keys) key: textOf(company, key)};
    final initial = editing == null
        ? current
        : {
            for (final key in verifiedFieldLabels.keys)
              key: textOf(caseOf(editing), _proposalKeys[key]!).isEmpty
                  ? current[key]
                  : textOf(caseOf(editing), _proposalKeys[key]!),
            'reason': textOf(caseOf(editing), 'reason'),
          };
    final values = await showRecordForm(
      context,
      title: editing == null ? 'Yêu cầu thay đổi thông tin' : 'Sửa yêu cầu thay đổi',
      fields: changeRequestFields,
      initial: initial,
      note:
          'Chỉ sửa những thông tin cần thay đổi. Thông tin hiện tại được giữ nguyên cho đến khi quản trị nền tảng duyệt.',
    );
    if (values == null || !context.mounted) return;
    final changed = <String, Object?>{
      for (final key in verifiedFieldLabels.keys)
        if (textOf(values, key).trim() != (current[key] ?? '').trim())
          key: textOf(values, key).trim(),
    };
    if (changed.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Chưa có thông tin nào khác với hiện tại.')));
      return;
    }
    final payload = {'reason': textOf(values, 'reason').trim(), ...changed};
    if (editing == null) {
      await cubit.createChangeRequest(payload);
    } else {
      await cubit.updateChangeRequest(editing, payload);
    }
  }

  @override
  Widget build(BuildContext context) {
    final company = context.select<CompanyCubit, Json>(
      (cubit) => jsonObject(cubit.state.profile?['company'] ?? {}),
    );
    return BlocConsumer<VerificationCubit, VerificationState>(
      listenWhen: (previous, next) => next.failure != null && previous.failure != next.failure,
      listener: (context, state) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(verificationFailure(state.failure!)))),
      builder: (context, state) {
        final cubit = context.read<VerificationCubit>();
        final active = textOf(company, 'status') == 'ACTIVE';
        return Scaffold(
          appBar: AppBar(
            title: const Text('Xác minh & thay đổi thông tin'),
            actions: [
              IconButton(
                tooltip: 'Tải lại',
                onPressed: state.busy ? null : cubit.load,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: cubit.load,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.screen),
              children: [
                if (state.loading || state.busy) const LinearProgressIndicator(),
                RecordCard(
                  title: 'Thay đổi thông tin đã xác minh',
                  children: [
                    const Text(
                      'Tên pháp lý, mã số thuế, tên hiển thị, thông tin liên hệ và ngày thành lập chỉ thay đổi sau khi quản trị nền tảng duyệt.',
                    ),
                    const SizedBox(height: AppSpacing.s3),
                    FilledButton(
                      onPressed: state.writable && !state.hasOpenChangeRequest && active
                          ? () => _request(context, company)
                          : null,
                      child: const Text('Yêu cầu thay đổi thông tin'),
                    ),
                    if (company.isNotEmpty && !active)
                      const Text(
                        'Doanh nghiệp đang bị đình chỉ nên chưa thể gửi yêu cầu thay đổi.',
                      ),
                  ],
                ),
                for (final view in state.open)
                  _CaseCard(
                    key: ValueKey(textOf(caseOf(view), 'caseId')),
                    view: view,
                    company: company,
                    onEdit: () => _request(context, company, editing: view),
                  ),
                if (state.closed.isNotEmpty)
                  RecordCard(
                    title: 'Hồ sơ đã đóng',
                    children: [
                      for (final view in state.closed)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(verificationKindLabels[caseKind(view)] ?? ''),
                          subtitle: Text(
                            [
                              verificationStatusLabels[caseStatus(view)] ?? '',
                              _date(caseOf(view)['updatedAt']),
                              if (textOf(caseOf(view), 'decisionReason').isNotEmpty)
                                textOf(caseOf(view), 'decisionReason'),
                            ].join(' · '),
                          ),
                        ),
                    ],
                  ),
                RecordCard(
                  title: 'Lịch sử thay đổi hồ sơ',
                  children: [
                    if (state.changes.isEmpty) const Text('Chưa có thay đổi nào được ghi nhận.'),
                    for (final change in state.changes)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          _historyLabels[textOf(change, 'field')] ?? textOf(change, 'field'),
                        ),
                        subtitle: Text(
                          textOf(change, 'field') == 'DESCRIPTION'
                              ? 'Nội dung giới thiệu đã được cập nhật · ${_date(change['changedAt'])}'
                              : '${_historyValue(change, 'oldValue')} → ${_historyValue(change, 'newValue')} · ${_date(change['changedAt'])}',
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CaseCard extends StatefulWidget {
  const _CaseCard({super.key, required this.view, required this.company, required this.onEdit});
  final Json view;
  final Json company;
  final VoidCallback onEdit;
  @override
  State<_CaseCard> createState() => _CaseCardState();
}

class _CaseCardState extends State<_CaseCard> {
  String? documentType;
  bool _openingDocument = false;

  Future<void> _viewDocument(Json document) async {
    if (_openingDocument) return;
    setState(() => _openingDocument = true);
    try {
      final cubit = context.read<VerificationCubit>();
      final bytes = await cubit.repository.document(
        cubit.companyId,
        textOf(caseOf(widget.view), 'caseId'),
        textOf(document, 'documentId'),
      );
      if (!mounted) return;
      final type = textOf(document, 'contentType');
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
          fileName: textOf(document, 'fileName').split(RegExp(r'[/\\]')).last,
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
    final cubit = context.read<VerificationCubit>();
    final type = documentType;
    if (type == null) return;
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: RegistrationDocumentPolicy.types.keys.toList(),
      );
      if (file == null || !mounted) return;
      final invalid = RegistrationDocumentPolicy.validate(file.name, await file.length() ?? 0);
      if (invalid.isNotEmpty) {
        throw AppFailure(FailureCategory.validation, code: invalid, statusCode: 400);
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      await cubit.upload(widget.view, type, file.name, bytes);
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
    final state = context.watch<VerificationCubit>().state;
    final cubit = context.read<VerificationCubit>();
    final view = widget.view;
    final item = caseOf(view);
    final kind = caseKind(view);
    final status = caseStatus(view);
    final awaiting = status == 'AWAITING_OWNER';
    final documents = jsonRows(view['documents'] ?? []);
    final uploadable = jsonRows(view['uploadableDocuments'] ?? [])
        .where(
          (type) => !documents.any(
            (doc) => doc['submitted'] != true && doc['documentType'] == type['code'],
          ),
        )
        .toList();
    final requested = jsonRows(view['requestedDocuments'] ?? []);
    final history = jsonRows(view['history'] ?? []);
    final selected = uploadable.any((x) => textOf(x, 'code') == documentType)
        ? documentType
        : (uploadable.isEmpty ? null : textOf(uploadable.first, 'code'));
    if (selected != documentType) documentType = selected;
    final proposals = _proposalKeys.entries.where((e) => textOf(item, e.value).isNotEmpty).toList();
    return RecordCard(
      title: verificationKindLabels[kind] ?? '',
      status: verificationStatusLabels[status],
      statusTone: _statusTones[status],
      children: [
        if (view['overdue'] == true)
          const StatusBadge(label: 'Quá hạn nộp', tone: StatusTone.danger),
        if (kind == 'REVERIFICATION')
          InlineAlert(
            tone: AlertTone.warning,
            title: 'Nội dung từ quản trị nền tảng',
            message:
                '${textOf(item, 'decisionReason').isEmpty ? textOf(item, 'reason') : textOf(item, 'decisionReason')} Hạn nộp: ${_date(item['dueAt'])}.',
          )
        else ...[
          Text('Lý do: ${textOf(item, 'reason')}'),
          if (textOf(item, 'decisionReason').isNotEmpty)
            InlineAlert(
              tone: status == 'REJECTED' ? AlertTone.danger : AlertTone.warning,
              title: 'Phản hồi của quản trị nền tảng',
              message: textOf(item, 'decisionReason'),
            ),
          for (final entry in proposals)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(verifiedFieldLabels[entry.key] ?? entry.key),
              subtitle: Text(
                '${textOf(widget.company, entry.key).isEmpty ? 'Không có' : textOf(widget.company, entry.key)} → ${textOf(item, entry.value)}',
              ),
            ),
        ],
        if (requested.isNotEmpty) ...[
          const Text('Giấy tờ được yêu cầu:'),
          for (final doc in requested) Text('• ${textOf(doc, 'name')}'),
        ],
        const SizedBox(height: AppSpacing.s2),
        if (documents.isEmpty) const Text('Chưa có giấy tờ.'),
        for (final doc in documents)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.description_outlined),
            title: Text(textOf(doc, 'fileName')),
            onTap: _openingDocument ? null : () => _viewDocument(doc),
            isThreeLine: true,
            subtitle: Text(
              '${textOf(doc, 'documentTypeName')}${doc['submitted'] == true ? ' · Đã nộp' : ''}\n${_openingDocument ? 'Đang mở…' : 'Chạm để xem ảnh hoặc lưu tệp'}',
            ),
            trailing: awaiting && doc['submitted'] != true
                ? IconButton(
                    tooltip: 'Xóa giấy tờ',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: state.writable
                        ? () async {
                            if (await showConfirmSheet(
                              context,
                              title: 'Xóa giấy tờ',
                              message: 'Xóa "${textOf(doc, 'fileName')}" khỏi hồ sơ?',
                              confirmLabel: 'Xóa tệp',
                            )) {
                              await cubit.deleteDocument(view, textOf(doc, 'documentId'));
                            }
                          }
                        : null,
                  )
                : null,
          ),
        if (awaiting)
          const Text(
            'Mỗi loại giấy tờ chỉ được tải 1 file trong lần nộp hiện tại. Xóa file mới nếu muốn thay file; giấy tờ đã nộp được giữ trong lịch sử.',
          ),
        if (awaiting && uploadable.isNotEmpty) ...[
          DropdownButtonFormField<String>(
            isExpanded: true,
            itemHeight: null,
            isDense: MediaQuery.textScalerOf(context).scale(14) <= 18,
            initialValue: selected,
            decoration: const InputDecoration(labelText: 'Loại giấy tờ'),
            items: [
              for (final type in uploadable)
                DropdownMenuItem(value: textOf(type, 'code'), child: Text(textOf(type, 'name'))),
            ],
            onChanged: (value) => setState(() => documentType = value),
          ),
          OutlinedButton(
            onPressed: state.writable ? _upload : null,

            child: const Text('Tải giấy tờ lên'),
          ),
        ],
        Wrap(
          spacing: AppSpacing.s2,
          children: [
            if (awaiting)
              FilledButton(
                onPressed: state.writable ? () => cubit.submit(view) : null,
                child: Text(
                  kind == 'CHANGE_REQUEST'
                      ? (item['submittedAt'] == null ? 'Gửi duyệt' : 'Gửi duyệt lại')
                      : (item['submittedAt'] == null ? 'Nộp hồ sơ' : 'Nộp lại hồ sơ'),
                ),
              ),
            if (awaiting && kind == 'CHANGE_REQUEST')
              OutlinedButton(
                onPressed: state.writable ? widget.onEdit : null,
                child: const Text('Sửa yêu cầu'),
              ),
            // Before the platform decides, the owner can take the request back to edit it, or cancel it.
            if (kind == 'CHANGE_REQUEST' && (status == 'SUBMITTED' || status == 'UNDER_REVIEW'))
              OutlinedButton(
                onPressed: state.writable ? () => cubit.recall(view) : null,
                child: const Text('Rút lại để sửa'),
              ),
            if (kind == 'CHANGE_REQUEST' &&
                (status == 'AWAITING_OWNER' || status == 'SUBMITTED' || status == 'UNDER_REVIEW'))
              TextButton(
                onPressed: state.writable
                    ? () async {
                        if (await showConfirmSheet(
                          context,
                          title: 'Hủy yêu cầu',
                          message: 'Hủy yêu cầu thay đổi thông tin này?',
                          confirmLabel: 'Hủy yêu cầu',
                        )) {
                          await cubit.cancel(view);
                        }
                      }
                    : null,
                child: const Text('Hủy yêu cầu'),
              ),
          ],
        ),
        if (history.isNotEmpty) ...[
          const Text('Diễn biến:'),
          for (final entry in history)
            Text(
              '• ${verificationStatusLabels[textOf(entry, 'toStatus')] ?? ''} · ${_date(entry['changedAt'])}${textOf(entry, 'reason').isEmpty ? '' : '\n  ${textOf(entry, 'reason')}'}',
            ),
        ],
      ],
    );
  }
}
