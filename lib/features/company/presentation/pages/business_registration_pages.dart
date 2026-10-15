import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/record_form.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../../account/presentation/account_route_paths.dart';
import '../../../auth/presentation/auth_route_paths.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../data/business_registration_repository.dart';
import '../bloc/business_registration_cubit.dart';
import '../company_fields.dart';
import '../company_routes.dart';

const registrationFields = [
  RecordField('taxId', 'Mã số thuế', required: true, maxLength: 50),
  RecordField('legalName', 'Tên pháp lý', required: true, maxLength: 255),
  ...profileFields,
];
String? registrationFailure(AppFailure failure) => switch (failure.code) {
  'REGISTRATION_SUPPLEMENT_REQUIRED' =>
    'Hãy sửa thông tin hoặc bổ sung giấy tờ sau lần xét duyệt trước khi nộp lại.',
  'REGISTRATION_NOT_EDITABLE' ||
  'LEGAL_IDENTITY_LOCKED' => 'Hồ sơ không còn cho phép chỉnh sửa. Hãy tải lại trạng thái mới nhất.',
  'REGISTRATION_DOCUMENT_TYPE_INVALID' => 'Chỉ nhận giấy tờ PDF, PNG hoặc JPEG.',
  'REGISTRATION_DOCUMENT_SIZE_INVALID' => 'Tệp trống hoặc vượt quá dung lượng cho phép.',
  'REGISTRATION_LEGAL_DOCUMENT_REQUIRED' || 'BUSINESS_REGISTRATION_CERTIFICATE_REQUIRED' =>
    'Hãy tải giấy chứng nhận đăng ký doanh nghiệp trước khi nộp.',
  _ => null,
};

class BusinessRegistrationsPage extends StatelessWidget {
  const BusinessRegistrationsPage({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => RegistrationListCubit(context.read<BusinessRegistrationRepository>())..load(),
    child: const _RegistrationList(),
  );
}

class _RegistrationList extends StatelessWidget {
  const _RegistrationList();
  @override
  Widget build(BuildContext context) => BlocBuilder<RegistrationListCubit, RegistrationListState>(
    builder: (context, state) {
      final cubit = context.read<RegistrationListCubit>();
      final verified = context.select(
        (AuthBloc bloc) => bloc.state.account?.emailVerifiedAt != null,
      );
      return Scaffold(
        appBar: AppBar(
          title: const Text('Hồ sơ doanh nghiệp'),
          actions: [
            IconButton(
              tooltip: 'Tài khoản của tôi',
              onPressed: () => context.push(AccountRoutePaths.account),
              icon: const Icon(Icons.person_outline),
            ),
            IconButton(
              tooltip: 'Đăng xuất',
              onPressed: () => context.read<AuthBloc>().add(const AuthLogoutRequested()),
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: cubit.load,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
              const Text(
                'Nộp hồ sơ để Super Admin xét duyệt. Sau khi được duyệt, doanh nghiệp có thể xin gia nhập nhiều hiệp hội.',
              ),
              if (!verified) ...[
                const Text('Xác minh email tài khoản trước khi tạo hồ sơ.'),
                TextButton(
                  onPressed: () => context.push(
                    AuthRoutePaths.verifyEmail,
                    extra: context.read<AuthBloc>().state.account?.email,
                  ),
                  child: const Text('Xác minh email'),
                ),
              ],
              FilledButton(
                onPressed: verified && !state.loading
                    ? () => context.push('$businessRegistrationsPath/new')
                    : null,
                child: const Text('Tạo hồ sơ doanh nghiệp'),
              ),
              if (state.loading) const LinearProgressIndicator(),
              if (state.failure != null) RecordError(failure: state.failure!, reload: cubit.load),
              if (!state.loading && state.items.isEmpty && state.failure == null)
                const Text('Bạn chưa có hồ sơ doanh nghiệp.'),
              for (final item in state.items)
                RecordCard(
                  title: textOf(item, 'displayName'),
                  status: textOf(item, 'status'),
                  children: [
                    RecordFacts(
                      row: item,
                      fields: const {
                        'legalName': 'Tên pháp lý',
                        'taxId': 'Mã số thuế',
                        'decisionReason': 'Lý do xét duyệt',
                        'submittedAt': 'Ngày nộp',
                      },
                    ),
                    TextButton(
                      onPressed: () => context.push(
                        '$businessRegistrationsPath/${textOf(item, 'registrationId')}',
                      ),
                      child: const Text('Xem hồ sơ'),
                    ),
                  ],
                ),
              if (state.page * 20 < state.total)
                OutlinedButton(
                  onPressed: state.loading ? null : () => cubit.load(more: true),
                  child: const Text('Xem thêm'),
                ),
              TextButton(
                onPressed: () => context.push(companyAccessPath),
                child: const Text('Kiểm tra quyền doanh nghiệp sau khi được duyệt'),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class BusinessRegistrationPage extends StatelessWidget {
  const BusinessRegistrationPage({super.key, this.id});
  final String? id;
  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey(id),
    create: (_) =>
        BusinessRegistrationCubit(context.read<BusinessRegistrationRepository>(), id)..load(),
    child: _RegistrationDetail(isNew: id == null),
  );
}

class _RegistrationDetail extends StatefulWidget {
  const _RegistrationDetail({required this.isNew});
  final bool isNew;
  @override
  State<_RegistrationDetail> createState() => _RegistrationDetailState();
}

class _RegistrationDetailState extends State<_RegistrationDetail> {
  bool editing = false;
  String documentType = 'BUSINESS_REGISTRATION_CERTIFICATE';
  Future<void> upload() async {
    final cubit = context.read<BusinessRegistrationCubit>();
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
      await cubit.upload(documentType, file.name, bytes);
    } catch (error) {
      if (mounted) {
        final message = error is AppFailure ? registrationFailure(error) : null;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message ?? 'Không đọc được giấy tờ. Vui lòng chọn lại tệp.')),
        );
      }
    }
  }

  Future<void> download(Json document) async {
    try {
      final cubit = context.read<BusinessRegistrationCubit>();
      final bytes = await cubit.repository.download(cubit.id!, textOf(document, 'documentId'));
      await FilePicker.saveFile(
        fileName: textOf(document, 'fileName').split(RegExp(r'[/\\]')).last,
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

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<BusinessRegistrationCubit, BusinessRegistrationState>(
    builder: (context, state) {
      final cubit = context.read<BusinessRegistrationCubit>();
      return Scaffold(
        appBar: AppBar(title: Text(widget.isNew ? 'Tạo hồ sơ doanh nghiệp' : 'Chi tiết hồ sơ')),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            TextButton(
              onPressed: () => context.go(businessRegistrationsPath),
              child: const Text('Hồ sơ của tôi'),
            ),
            if (state.loading || state.busy) const LinearProgressIndicator(),
            if (state.failure != null)
              RecordError(
                failure: state.failure!,
                message: registrationFailure(state.failure!),
                reload: widget.isNew ? () => context.go(businessRegistrationsPath) : cubit.load,
              ),
            if (state.success.isNotEmpty)
              InlineAlert(message: state.success, tone: AlertTone.success),
            if (widget.isNew && state.reloadRequired)
              const Text(
                'Chưa xác nhận được kết quả tạo hồ sơ. Kiểm tra Hồ sơ của tôi trước khi tạo thêm.',
              ),
            if (widget.isNew || (editing && state.editable))
              BusinessRegistrationForm(
                initial: state.company,
                busy: !state.writable,
                onSave: (fields) async {
                  if (widget.isNew) {
                    final id = await cubit.create(fields);
                    if (id != null && context.mounted) context.go('$businessRegistrationsPath/$id');
                    return id != null;
                  }
                  final saved = await cubit.save(fields);
                  if (saved && mounted) setState(() => editing = false);
                  return saved;
                },
              ),
            if (state.view != null) ...[
              RecordCard(
                title: textOf(state.company, 'displayName'),
                status: textOf(state.registration, 'status'),
                children: [
                  RecordFacts(
                    row: state.company,
                    fields: {for (final field in registrationFields) field.key: field.label},
                  ),
                  RecordFacts(
                    row: state.registration,
                    fields: const {
                      'decisionReason': 'Lý do xét duyệt',
                      'submittedAt': 'Ngày nộp',
                      'reviewedAt': 'Ngày xét duyệt',
                    },
                  ),
                  if (const ['NEED_MORE_INFO', 'REJECTED'].contains(state.registration['status']))
                    const Text(
                      'Sửa thông tin hoặc bổ sung giấy tờ rồi nộp lại chính hồ sơ này. Không cần tạo doanh nghiệp mới.',
                    ),
                  if (state.registration['status'] == 'APPROVED') ...[
                    const Text(
                      'Hồ sơ đã được Super Admin duyệt. Kiểm tra quyền với IAM để vào khu vực doanh nghiệp.',
                    ),
                    TextButton(
                      onPressed: () => context.push(companyAccessPath),
                      child: const Text('Kiểm tra quyền doanh nghiệp'),
                    ),
                  ],
                  if (state.editable)
                    OutlinedButton(
                      onPressed: state.writable ? () => setState(() => editing = !editing) : null,
                      child: Text(editing ? 'Đóng chỉnh sửa' : 'Sửa hồ sơ / bổ sung'),
                    ),
                ],
              ),
              RecordCard(
                title: 'Giấy tờ doanh nghiệp',
                children: [
                  for (final document in state.documents)
                    TextButton(
                      onPressed: state.busy ? null : () => download(document),
                      child: Text('Tải ${textOf(document, 'fileName')}'),
                    ),
                  if (state.documents.isEmpty) const Text('Chưa có giấy tờ.'),
                  if (state.editable) ...[
                    const Text(
                      'PDF, PNG hoặc JPEG; tối đa ${RegistrationDocumentPolicy.maxBytes ~/ (1024 * 1024)} MB. Cần giấy chứng nhận đăng ký doanh nghiệp trước khi nộp.',
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: documentType,
                      decoration: const InputDecoration(labelText: 'Loại giấy tờ'),
                      items: const [
                        DropdownMenuItem(
                          value: 'BUSINESS_REGISTRATION_CERTIFICATE',
                          child: Text('Giấy chứng nhận đăng ký doanh nghiệp'),
                        ),
                        DropdownMenuItem(value: 'EVIDENCE', child: Text('Giấy tờ bổ sung')),
                      ],
                      isExpanded: true,
                      onChanged: state.writable
                          ? (value) => setState(() => documentType = value!)
                          : null,
                    ),
                    OutlinedButton(
                      onPressed: state.writable ? upload : null,
                      child: const Text('Tải giấy tờ lên'),
                    ),
                    FilledButton(
                      onPressed: state.writable && !editing ? cubit.submit : null,
                      child: Text(
                        state.registration['status'] == 'DRAFT' ? 'Nộp hồ sơ' : 'Nộp lại hồ sơ',
                      ),
                    ),
                  ],
                ],
              ),
              RecordCard(
                title: 'Lịch sử xét duyệt',
                children: [
                  if (state.history.isEmpty) const Text('Chưa có lịch sử xét duyệt.'),
                  for (final entry in state.history)
                    ListTile(
                      title: Text(statusLabel(textOf(entry, 'toStatus'))),
                      subtitle: Text(
                        [
                          textOf(entry, 'reason'),
                          textOf(entry, 'changedAt'),
                        ].where((s) => s.isNotEmpty).join(' · '),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      );
    },
  );
}

/// Controllers belong to this form, so refetches and failed saves retain the user's corrections.
class BusinessRegistrationForm extends StatefulWidget {
  const BusinessRegistrationForm({
    super.key,
    this.initial = const {},
    required this.busy,
    required this.onSave,
  });
  final Json initial;
  final bool busy;
  final Future<bool> Function(Json) onSave;
  @override
  State<BusinessRegistrationForm> createState() => _BusinessRegistrationFormState();
}

class _BusinessRegistrationFormState extends State<BusinessRegistrationForm> {
  final form = GlobalKey<FormState>();
  late final controllers = {
    for (final field in registrationFields)
      field.key: TextEditingController(text: textOf(widget.initial, field.key)),
  };
  @override
  void dispose() {
    for (final controller in controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
    key: form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final field in registrationFields)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.s3),
            child: TextFormField(
              controller: controllers[field.key],
              enabled: !widget.busy,
              decoration: InputDecoration(labelText: field.label),
              maxLength: field.maxLength,
              maxLines: field.kind == FieldKind.multiline ? 3 : 1,
              validator: (supplied) {
                final value = supplied?.trim() ?? '';
                if (field.required && value.isEmpty) {
                  return 'Vui lòng nhập ${field.label.toLowerCase()}.';
                }
                if (field.maxLength != null && value.length > field.maxLength!) {
                  return 'Tối đa ${field.maxLength} ký tự.';
                }
                if (value.isNotEmpty &&
                    field.kind == FieldKind.date &&
                    (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value) ||
                        DateTime.tryParse(value)?.toIso8601String().substring(0, 10) != value)) {
                  return 'Nhập ngày YYYY-MM-DD hợp lệ.';
                }
                if (value.isNotEmpty &&
                    field.kind == FieldKind.url &&
                    !const ['http', 'https'].contains(Uri.tryParse(value)?.scheme)) {
                  return 'Nhập URL http hoặc https.';
                }
                return null;
              },
            ),
          ),
        FilledButton(
          onPressed: widget.busy
              ? null
              : () async {
                  if (!form.currentState!.validate()) return;
                  final fields = <String, dynamic>{
                    for (final field in registrationFields)
                      field.key: controllers[field.key]!.text.trim().isEmpty
                          ? null
                          : controllers[field.key]!.text.trim(),
                  };
                  await widget.onSave(fields);
                },
          child: const Text('Lưu hồ sơ'),
        ),
      ],
    ),
  );
}
