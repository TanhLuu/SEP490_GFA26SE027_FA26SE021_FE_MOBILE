import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/utils/date_format.dart' show displayValue;
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/record_form.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../../account/presentation/account_route_paths.dart';
import '../../../auth/presentation/auth_route_paths.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../data/business_registration_repository.dart';
import '../../data/company_repository.dart';
import '../registration_approval_progress.dart';
import '../bloc/business_registration_cubit.dart';
import '../company_fields.dart';
import '../company_profile_validation.dart';
import '../company_routes.dart';

const registrationFields = [
  RecordField('taxId', 'Mã số thuế', required: true, maxLength: 10, validator: validateCompanyTax),
  RecordField(
    'legalName',
    'Tên pháp lý',
    required: true,
    maxLength: 255,
    validator: validateCompanyName,
  ),
  ...profileFields,
];
String? registrationFailure(AppFailure failure) => switch (failure.code) {
  'REGISTRATION_ACCOUNT_CONFLICT' =>
    'Tài khoản đang có nhiều hồ sơ doanh nghiệp. Liên hệ quản trị viên để đối soát trước khi nộp hoặc duyệt.',
  'REGISTRATION_ALREADY_EXISTS' =>
    'Bạn đã có hồ sơ doanh nghiệp. Mở Hồ sơ của tôi để theo dõi hoặc bổ sung.',
  'COMPANY_TAX_ID_IN_USE' => 'Mã số thuế đã được đăng ký trên hệ thống.',
  'REGISTRATION_SUPPLEMENT_REQUIRED' =>
    'Hãy sửa thông tin hoặc bổ sung giấy tờ sau lần xét duyệt trước khi nộp lại.',
  'REGISTRATION_NOT_EDITABLE' ||
  'LEGAL_IDENTITY_LOCKED' => 'Hồ sơ không còn cho phép chỉnh sửa. Hãy tải lại trạng thái mới nhất.',
  'REGISTRATION_DOCUMENT_TYPE_INVALID' => 'Chỉ nhận giấy tờ PDF, PNG hoặc JPEG.',
  'REGISTRATION_DOCUMENT_SIZE_INVALID' => 'Tệp trống hoặc vượt quá dung lượng cho phép.',
  'DOCUMENT_TYPE_NOT_ACTIVE' =>
    'Loại giấy tờ đã ngừng sử dụng. Tải lại danh mục và chọn loại khác.',
  'DOCUMENT_TYPE_ALREADY_UPLOADED' =>
    'Loại giấy tờ này đã có 1 file. Xóa file cũ trước khi tải lại.',
  'DOCUMENT_TYPE_CATALOG_UNAVAILABLE' =>
    'Chưa tải được danh mục loại giấy tờ. Vui lòng thử lại sau.',
  'REGISTRATION_DOCUMENT_COUNT_LIMIT' =>
    'Mỗi hồ sơ tối đa 20 tệp. Xóa tệp không còn sử dụng trước khi tải thêm.',
  'REGISTRATION_DOCUMENT_TOTAL_LIMIT' => 'Tổng dung lượng hồ sơ không được vượt quá 50 MB.',
  'DOCUMENT_CONTENT_INVALID' => 'Tệp bị lỗi hoặc không đọc được. Chọn PDF hoặc ảnh hợp lệ.',
  'DOCUMENT_PAGE_LIMIT' => 'PDF được có từ 1 đến 200 trang.',
  'DOCUMENT_IMAGE_DIMENSIONS_INVALID' => 'Ảnh không hợp lệ hoặc vượt quá 20 triệu điểm ảnh.',
  'REGISTRATION_DOCUMENTS_REQUIRED' => 'Hãy tải đủ các giấy tờ bắt buộc còn thiếu trước khi nộp.',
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
              if (state.total == 1 &&
                  state.items.length == 1 &&
                  const [
                    'SUBMITTED',
                    'UNDER_REVIEW',
                    'APPROVED',
                  ].contains(state.items.first['status']))
                RegistrationApprovalProgress(
                  status: textOf(state.items.first, 'status'),
                  companyId: textOf(state.items.first, 'companyId'),
                  repository: CompanyRepository(context.read<BusinessRegistrationRepository>().api),
                  busy: state.loading,
                  reload: () => cubit.load(),
                ),
              if (state.page > 0 &&
                  state.total == 0 &&
                  state.items.isEmpty &&
                  state.failure == null)
                FilledButton(
                  onPressed: verified && !state.loading
                      ? () async {
                          await context.push('$businessRegistrationsPath/new');
                          if (context.mounted) await cubit.load();
                        }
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
  String? documentType;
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
      if (documentType == null) return;
      final ok = await cubit.upload(documentType!, file.name, bytes);
      if (!ok && mounted && cubit.state.failure?.code == 'DOCUMENT_TYPE_NOT_ACTIVE') {
        await cubit.load();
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

  Future<void> deleteDocument(Json document) async {
    final cubit = context.read<BusinessRegistrationCubit>();
    if (!cubit.state.editable || !cubit.state.writable) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: const Text('Xóa giấy tờ'),
        content: Text(
          'Xóa "${textOf(document, 'fileName')}" khỏi hồ sơ? Nếu xóa giấy đăng ký kinh doanh, bạn cần tải giấy hợp lệ lên lại trước khi gửi.',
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
    if (confirmed == true && mounted) await cubit.deleteDocument(textOf(document, 'documentId'));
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
                  if (const [
                    'SUBMITTED',
                    'UNDER_REVIEW',
                    'APPROVED',
                  ].contains(state.registration['status']))
                    RegistrationApprovalProgress(
                      status: textOf(state.registration, 'status'),
                      companyId: textOf(state.company, 'companyId'),
                      repository: CompanyRepository(cubit.repository.api),
                      busy: state.loading || state.busy,
                      reload: cubit.load,
                    ),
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
                    Wrap(
                      spacing: 8,
                      children: [
                        Text(
                          textOf(document, 'documentTypeName').isEmpty
                              ? 'Giấy tờ doanh nghiệp'
                              : textOf(document, 'documentTypeName'),
                        ),
                        TextButton(
                          onPressed: state.busy ? null : () => download(document),
                          child: Text('Tải ${textOf(document, 'fileName')}'),
                        ),
                        if (state.editable)
                          OutlinedButton(
                            onPressed: state.writable ? () => deleteDocument(document) : null,

                            child: Text('Xóa tệp ${textOf(document, 'fileName')}'),
                          ),
                      ],
                    ),
                  if (state.documents.isEmpty) const Text('Chưa có giấy tờ.'),
                  if (state.editable) ...[
                    const Text(
                      'Mỗi loại giấy tờ chỉ tải 1 file. Xóa file cũ nếu muốn thay file. PDF, PNG hoặc JPEG; tối đa ${RegistrationDocumentPolicy.maxBytes ~/ (1024 * 1024)} MB mỗi tệp. Tối đa 20 tệp, tổng 50 MB; PDF tối đa 200 trang, ảnh tối đa 20 triệu điểm ảnh.',
                    ),
                    if (state.documentTypes.isEmpty)
                      const Text('Hiện không có loại giấy tờ đang sử dụng để tải tệp.')
                    else ...[
                      const SizedBox(height: AppSpacing.s3),
                      Text(
                        state.documentTypes.any((x) => x['isRequired'] == true)
                            ? 'Giấy tờ bắt buộc · Còn thiếu ${state.missingDocumentTypes.length} loại'
                            : 'Hiện không có loại giấy tờ bắt buộc. Bạn có thể nộp hồ sơ.',
                      ),
                      for (final type in state.documentTypes.where((x) => x['isRequired'] == true))
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            state.missingDocumentTypes.any((x) => x['code'] == type['code'])
                                ? Icons.schedule
                                : Icons.check_circle_outline,
                          ),
                          title: Text(textOf(type, 'name')),
                          subtitle: Text(
                            state.missingDocumentTypes.any((x) => x['code'] == type['code'])
                                ? 'Chưa tải'
                                : 'Đã tải',
                          ),
                        ),
                      if (!state.documentsComplete)
                        const Text('Cần tải đủ từng loại giấy tờ bắt buộc trước khi nộp hồ sơ.'),
                      const SizedBox(height: AppSpacing.s3),
                      if (state.availableDocumentTypes.isEmpty)
                        const Text(
                          'Các loại giấy tờ hiện có đã được tải đủ. Xóa file cũ nếu muốn thay file.',
                        )
                      else ...[
                        DropdownButtonFormField<String>(
                          itemHeight: null,
                          isDense: MediaQuery.textScalerOf(context).scale(14) <= 18,
                          key: ValueKey(
                            state.availableDocumentTypes.any((x) => x['code'] == documentType)
                                ? documentType
                                : state.availableDocumentTypes.first['code'],
                          ),
                          initialValue:
                              state.availableDocumentTypes.any((x) => x['code'] == documentType)
                              ? documentType
                              : textOf(state.availableDocumentTypes.first, 'code'),
                          decoration: const InputDecoration(labelText: 'Loại giấy tờ'),
                          items: [
                            for (final type in state.availableDocumentTypes)
                              DropdownMenuItem(
                                value: textOf(type, 'code'),
                                child: Text(
                                  '${textOf(type, 'name')}${type['isRequired'] == true ? ' (bắt buộc)' : ''}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          isExpanded: true,
                          onChanged: state.writable
                              ? (value) => setState(() => documentType = value)
                              : null,
                        ),
                        OutlinedButton(
                          onPressed: state.writable && state.documents.length < 20
                              ? () {
                                  documentType =
                                      state.availableDocumentTypes.any(
                                        (x) => x['code'] == documentType,
                                      )
                                      ? documentType
                                      : textOf(state.availableDocumentTypes.first, 'code');
                                  upload();
                                }
                              : null,
                          child: const Text('Tải giấy tờ lên'),
                        ),
                      ],
                    ],
                    FilledButton(
                      onPressed: state.writable && !editing && state.documentsComplete
                          ? cubit.submit
                          : null,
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
                          displayValue(textOf(entry, 'changedAt')),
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
        const Padding(
          padding: EdgeInsets.only(bottom: AppSpacing.s3),
          child: Text(
            'Điền đầy đủ tất cả thông tin bên dưới. Giấy tờ theo yêu cầu được tải lên sau khi lưu.',
          ),
        ),
        for (final field in registrationFields)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.s3),
            child: TextFormField(
              controller: controllers[field.key],
              enabled: !widget.busy,
              decoration: InputDecoration(labelText: field.label),
              maxLength: field.maxLength,
              keyboardType: field.key == 'taxId' || field.key == 'phone'
                  ? TextInputType.number
                  : field.kind == FieldKind.email
                  ? TextInputType.emailAddress
                  : null,
              maxLines: field.kind == FieldKind.multiline ? 3 : 1,
              validator: field.validator,
            ),
          ),
        FilledButton(
          onPressed: widget.busy
              ? null
              : () async {
                  if (!form.currentState!.validate()) return;
                  final fields = <String, dynamic>{
                    'logoObjectKey': widget.initial['logoObjectKey'],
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
