import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../core/auth/access_context.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/error/failure_messages.dart';
import '../../../core/network/json_readers.dart';
import '../../../core/widgets/inline_alert.dart';
import '../../../core/widgets/record_form.dart';
import '../../../core/widgets/record_widgets.dart';
import '../../auth/presentation/bloc/auth_bloc.dart';
import '../data/support_repository.dart';
import '../data/support_images.dart';
import 'support_image_picker.dart';
import 'support_received_image.dart';
import '../../../app/router/business_shell.dart';

const supportPath = '/support';
String supportRequestPath(String id) => '$supportPath/${Uri.encodeComponent(id)}';

List<RouteBase> supportRoutes() => [
  GoRoute(
    path: supportPath,
    builder: (_, state) =>
        SupportListPage(initialTenantId: state.uri.queryParameters['associationId']),
  ),
  GoRoute(
    path: '$supportPath/:id',
    builder: (_, state) => SupportDetailPage(requestId: state.pathParameters['id']!),
  ),
];

const supportStatuses = {
  'OPEN': 'Chờ xử lý',
  'IN_PROGRESS': 'Đang xử lý',
  'RESOLVED': 'Đã giải quyết',
};

const _requestFields = [
  RecordField('subject', 'Tiêu đề', required: true, maxLength: 200),
  RecordField('description', 'Mô tả', required: true, maxLength: 8000, kind: FieldKind.multiline),
];

/// The owner's company as IAM resolved it; never taken from a route parameter.
String? _ownerCompany(BuildContext context) {
  final access = context.read<AuthBloc>().state.access;
  return access is ResolvedAccess && access.scopeType == 'COMPANY' ? access.scopeId : null;
}

String _message(Object error) =>
    error is AppFailure ? failureMessage(error) : 'Đã xảy ra lỗi. Vui lòng thử lại.';

class SupportListPage extends StatefulWidget {
  const SupportListPage({super.key, this.initialTenantId});
  final String? initialTenantId;
  @override
  State<SupportListPage> createState() => _SupportListPageState();
}

class _SupportListPageState extends State<SupportListPage> {
  List<Json>? _items;
  List<Json> _recipients = const [];
  String? _recipientError;
  bool _loadingRecipients = true;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
    _loadRecipients();
  }

  Future<void> _loadRecipients() async {
    final company = _ownerCompany(context);
    if (company == null) {
      setState(() => _loadingRecipients = false);
      return;
    }
    try {
      final recipients = await context.read<SupportRepository>().recipients(company);
      if (mounted) {
        setState(() {
          _recipientError = null;
          _recipients = recipients;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _recipientError =
              'Chưa tải được các hiệp hội liên quan. Bạn vẫn có thể gửi BizConnect.',
        );
      }
    } finally {
      if (mounted) setState(() => _loadingRecipients = false);
    }
  }

  Future<void> _load() async {
    final company = _ownerCompany(context);
    if (company == null) return;
    setState(() => _error = null);
    try {
      final items = await context.read<SupportRepository>().list(company);
      if (mounted) setState(() => _items = items);
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
    }
  }

  Future<void> _create() async {
    final company = _ownerCompany(context);
    if (company == null || _busy) return;
    final repository = context.read<SupportRepository>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final images = <SupportDraftImage>[];
      final selected = await showRecordForm(
        context,
        title: 'Gửi yêu cầu hỗ trợ',
        footer: SupportImagePicker(
          onChanged: (value) => images
            ..clear()
            ..addAll(value),
        ),
        fields: [
          RecordField(
            'recipientTenantId',
            'Nơi nhận hỗ trợ',
            required: true,
            options: {
              'PLATFORM': 'BizConnect',
              for (final item in _recipients)
                textOf(item, 'tenantId'): 'Hiệp hội: ${textOf(item, 'displayName')}',
            },
          ),
          ..._requestFields,
        ],
        initial: {
          'recipientTenantId':
              _recipients.any((item) => textOf(item, 'tenantId') == widget.initialTenantId)
              ? widget.initialTenantId
              : 'PLATFORM',
        },
        note:
            'BizConnect hỗ trợ tài khoản, hồ sơ và lỗi hệ thống. Hiệp hội hỗ trợ hội viên, hội phí, quyền lợi và sự kiện.',
      );
      if (selected == null || !mounted) return;
      final created = await repository.create(company, selected, images: images);
      if (!mounted) return;
      await context.push(supportRequestPath(textOf(created, 'supportRequestId')));
      if (mounted) await _load();
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: businessAppBar(context, AppBar(title: const Text('Hỗ trợ'))),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _busy || _loadingRecipients ? null : _create,
      icon: const Icon(Icons.add),
      label: const Text('Gửi yêu cầu'),
    ),
    body: RefreshIndicator(
      onRefresh: () async {
        await Future.wait([_load(), _loadRecipients()]);
      },
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          if (_ownerCompany(context) == null)
            const InlineAlert(message: 'Quyền chủ doanh nghiệp chưa được xác nhận.'),
          const Text(
            'Gửi yêu cầu tới BizConnect hoặc hiệp hội liên quan, kể cả khi doanh nghiệp đang bị đình chỉ.',
          ),
          const SizedBox(height: AppSpacing.s3),
          if (_recipientError != null) ...[
            InlineAlert(tone: AlertTone.warning, message: _recipientError!),
            TextButton(onPressed: _loadRecipients, child: const Text('Thử lại danh sách hiệp hội')),
          ],
          if (_error != null) InlineAlert(tone: AlertTone.danger, message: _error!),
          if (_items == null && _error == null) const LinearProgressIndicator(),
          if (_items != null && _items!.isEmpty) const Text('Chưa có yêu cầu hỗ trợ nào.'),
          for (final item in _items ?? const <Json>[])
            Card(
              child: ListTile(
                title: Text(textOf(item, 'subject')),
                subtitle: Text(
                  'Nơi nhận: ${textOf(item, 'recipientTenantId').isEmpty ? 'BizConnect' : (textOf(item, 'recipientName').isEmpty ? 'Hiệp hội' : textOf(item, 'recipientName'))}',
                ),
                trailing: Text(supportStatuses[textOf(item, 'status')] ?? textOf(item, 'status')),
                onTap: () async {
                  await context.push(supportRequestPath(textOf(item, 'supportRequestId')));
                  await _load();
                },
              ),
            ),
        ],
      ),
    ),
  );
}

class SupportDetailPage extends StatefulWidget {
  const SupportDetailPage({super.key, required this.requestId});
  final String requestId;
  @override
  State<SupportDetailPage> createState() => _SupportDetailPageState();
}

class _SupportDetailPageState extends State<SupportDetailPage> {
  final _body = TextEditingController();
  Json? _request;
  List<Json> _messages = const [];
  String? _error;
  bool _busy = false;
  // Kept until the server answers, so a retried send never posts the same message twice.
  ({String id, String fingerprint})? _pending;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final company = _ownerCompany(context);
    if (company == null) return;
    final repository = context.read<SupportRepository>();
    try {
      final request = await repository.detail(company, widget.requestId);
      final messages = await repository.messages(company, widget.requestId);
      if (!mounted) return;
      setState(() {
        _request = request;
        _messages = messages.reversed.toList();
        _error = null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
    }
  }

  Future<void> _send(String action) async {
    final company = _ownerCompany(context);
    final request = _request;
    if (company == null || request == null || _busy) return;
    final body = _body.text.trim();
    if (body.isEmpty) {
      setState(() => _error = 'Vui lòng nhập nội dung.');
      return;
    }
    final fingerprint = '$action\u0000$body';
    if (_pending?.fingerprint != fingerprint) {
      _pending = (id: newClientRequestId(), fingerprint: fingerprint);
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<SupportRepository>().send(
        company,
        widget.requestId,
        action,
        body,
        versionOf(request),
        _pending!.id,
      );
      _pending = null;
      _body.clear();
      await _load();
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static String _author(String role) => switch (role) {
    'SA' => 'Quản trị nền tảng',
    'BUSINESS' => 'Doanh nghiệp',
    'AA' => 'Hiệp hội',
    _ => 'Hệ thống',
  };

  @override
  Widget build(BuildContext context) {
    final request = _request;
    final status = request == null ? '' : textOf(request, 'status');
    final open = const ['OPEN', 'IN_PROGRESS'].contains(status);
    return Scaffold(
      appBar: AppBar(title: Text(request == null ? 'Yêu cầu hỗ trợ' : textOf(request, 'subject'))),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            if (_busy) const LinearProgressIndicator(),
            if (_error != null) InlineAlert(tone: AlertTone.danger, message: _error!),
            if (request == null && _error == null) const LinearProgressIndicator(),
            if (request != null) ...[
              RecordCard(
                title: textOf(request, 'subject'),
                subtitle: supportStatuses[status] ?? status,
                children: [
                  Text(
                    'Nơi nhận: ${textOf(request, 'recipientTenantId').isEmpty ? 'BizConnect — Quản trị nền tảng' : (textOf(request, 'recipientName').isEmpty ? 'Hiệp hội' : textOf(request, 'recipientName'))}',
                  ),
                  RecordFacts(row: request, fields: {'description': 'Mô tả'}),
                  if (textOf(request, 'resolutionText').isNotEmpty)
                    RecordFacts(row: request, fields: const {'resolutionText': 'Kết quả xử lý'}),
                ],
              ),
              for (final message in _messages)
                Card(
                  child: ListTile(
                    title: Text(_author(textOf(message, 'authorRole'))),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(textOf(message, 'body')),
                        for (final image in jsonRows(message['attachments'] ?? const []))
                          if (_ownerCompany(context) case final String company)
                            SupportReceivedImage(
                              key: ValueKey(
                                '$company/${widget.requestId}/${textOf(image, 'attachmentId')}',
                              ),
                              companyId: company,
                              requestId: widget.requestId,
                              attachmentId: textOf(image, 'attachmentId'),
                              fileName: textOf(image, 'fileName'),
                            ),
                      ],
                    ),
                  ),
                ),
              if (open || status == 'RESOLVED') ...[
                const SizedBox(height: AppSpacing.s3),
                TextField(
                  controller: _body,
                  enabled: !_busy,
                  maxLength: 8000,
                  minLines: 2,
                  maxLines: 6,
                  decoration: InputDecoration(
                    labelText: status == 'RESOLVED'
                        ? 'Vấn đề vẫn còn (nếu có)'
                        : 'Nội dung phản hồi',
                    border: const OutlineInputBorder(),
                  ),
                ),
                if (open)
                  FilledButton(
                    onPressed: _busy ? null : () => _send('messages'),
                    child: const Text('Gửi phản hồi'),
                  ),
                if (status == 'RESOLVED') ...[
                  OutlinedButton(
                    onPressed: _busy ? null : () => _send('reopen'),
                    child: const Text('Vẫn cần hỗ trợ'),
                  ),
                ],
              ],
            ],
          ],
        ),
      ),
    );
  }
}
