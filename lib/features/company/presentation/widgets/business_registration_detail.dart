import '../../domain/company_document.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/utils/date_format.dart' show displayValue;
import '../../../../core/widgets/d_list.dart';
import '../../../../core/widgets/inline_alert.dart';

import '../../../../core/widgets/record_widgets.dart';

import '../../domain/registration_document_policy.dart';
import '../../domain/company_repository.dart';
import '../registration_approval_progress.dart';
import '../bloc/business_registration_bloc.dart';

import '../company_routes.dart';
import '../pages/business_registration_pages_helpers.dart';
import 'business_registration_form.dart';
import 'registration_document_type_status.dart';

part 'registration_detail_rows.dart';
part 'registration_profile_panel.dart';
part 'registration_documents_panel.dart';

class BusinessRegistrationDetail extends StatefulWidget {
  const BusinessRegistrationDetail({super.key, required this.isNew});
  final bool isNew;
  @override
  State<BusinessRegistrationDetail> createState() => _RegistrationDetailState();
}

class _RegistrationDetailState extends State<BusinessRegistrationDetail> {
  bool editing = false;
  String? documentType;
  Future<void> upload() async {
    final bloc = context.read<BusinessRegistrationBloc>();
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
      if (documentType == null) return;
      final ok = await bloc.ask(
        BusinessRegistrationUploadRequested(documentType!, file.name, bytes),
      );
      if (!ok && mounted && bloc.state.failure?.code == 'DOCUMENT_TYPE_NOT_ACTIVE') {
        await bloc.ask(BusinessRegistrationLoadRequested());
      }
    } catch (error) {
      if (mounted) {
        final message = error is AppFailure ? registrationFailure(error) : null;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message ?? 'Không đọc được giấy tờ. Vui lòng chọn lại tệp.')),
        );
      }
    }
  }

  Future<void> deleteDocument(CompanyDocument document) async {
    final bloc = context.read<BusinessRegistrationBloc>();
    if (!bloc.state.editable || !bloc.state.writable) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: const Text('Xóa giấy tờ'),
        content: Text(
          'Xóa "${document.fileName}" khỏi hồ sơ? Nếu xóa giấy đăng ký kinh doanh, bạn cần tải giấy hợp lệ lên lại trước khi gửi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Quay lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xóa tệp'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await bloc.ask(BusinessRegistrationDeleteDocumentRequested(document.documentId));
    }
  }

  Future<bool> _saveFields(Map<String, dynamic> fields) async {
    final bloc = context.read<BusinessRegistrationBloc>();
    if (widget.isNew) {
      final id = await bloc.ask(BusinessRegistrationCreateRequested(fields));
      if (id != null && mounted) context.go('$businessRegistrationsPath/$id');
      return id != null;
    }
    final saved = await bloc.ask(BusinessRegistrationSaveRequested(fields));
    if (saved && mounted) setState(() => editing = false);
    return saved;
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<BusinessRegistrationBloc, BusinessRegistrationState>(
    builder: (context, state) {
      final bloc = context.read<BusinessRegistrationBloc>();
      return Scaffold(
        appBar: AppBar(
          actions: [
            TextButton(
              onPressed: () => context.go(businessRegistrationsPath),
              child: const Text('Hồ sơ của tôi'),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          children: [
            if (state.view == null)
              DLargeTitle(widget.isNew ? 'Tạo hồ sơ doanh nghiệp' : 'Chi tiết hồ sơ')
            else
              DDetailHeader(
                eyebrow: 'Hồ sơ doanh nghiệp',
                title: state.company.displayName,
                status: statusLabel(state.registration.status),
                statusColor: dStatusColor(state.registration.status),
              ),
            const SizedBox(height: 8),
            if (state.loading || state.busy) const LinearProgressIndicator(),
            if (state.failure != null)
              RecordError(
                failure: state.failure!,
                message: registrationFailure(state.failure!),
                reload: widget.isNew
                    ? () => context.go(businessRegistrationsPath)
                    : () => bloc.add(BusinessRegistrationLoadRequested()),
              ),
            if (state.success.isNotEmpty)
              InlineAlert(message: state.success, tone: AlertTone.success),
            if (widget.isNew &&
                state.reloadRequired &&
                state.failure?.code != 'REGISTRATION_ALREADY_EXISTS')
              const Text(
                'Chưa xác nhận được trạng thái hồ sơ. Kiểm tra Hồ sơ của tôi trước khi tạo thêm.',
              ),
            if ((widget.isNew && !state.loading && !state.reloadRequired) ||
                (editing && state.editable))
              BusinessRegistrationForm(
                initial: state.company,
                busy: !state.writable,
                onSave: _saveFields,
              ),
            if (state.view != null) ...[
              _RegistrationProfilePanel(
                state: state,
                editing: editing,
                onToggle: () => setState(() => editing = !editing),
              ),
              _RegistrationDocumentsPanel(
                state: state,
                editing: editing,
                documentType: documentType,
                onTypeChanged: (value) => setState(() => documentType = value),
                onDownload: download,
                onDelete: deleteDocument,
                onUpload: () {
                  documentType = state.availableDocumentTypes.any((x) => x.code == documentType)
                      ? documentType
                      : state.availableDocumentTypes.first.code;
                  upload();
                },
              ),
              _RegistrationReviewHistory(state: state),
            ],
          ],
        ),
      );
    },
  );
}
