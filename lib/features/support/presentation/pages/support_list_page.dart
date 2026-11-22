import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/json_readers.dart';
import '../../../../core/widgets/d_list.dart';
import '../../../../core/widgets/record_form.dart';
import '../support_image_picker.dart';
import '../../../../app/router/business_shell.dart';

import '../../domain/support_models.dart';
import '../../domain/support_draft_image.dart';
import '../../domain/support_repository.dart';
import '../support_routes.dart';
import '../widgets/support_view_helpers.dart';
import '../bloc/support_list_bloc.dart';
import '../widgets/support_inbox.dart';

const _requestFields = [
  RecordField('subject', 'Tiêu đề', required: true, maxLength: 200),
  RecordField('description', 'Mô tả', required: true, maxLength: 8000, kind: FieldKind.multiline),
];

class SupportListPage extends StatelessWidget {
  const SupportListPage({super.key, this.initialTenantId});
  final String? initialTenantId;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SupportListBloc(context.read<SupportRepository>(), supportOwnerCompany(context))
      ..add(SupportListLoadRequested())
      ..add(SupportListLoadRecipientsRequested()),
    child: _SupportListView(initialTenantId: initialTenantId),
  );
}

class _SupportListView extends StatefulWidget {
  const _SupportListView({this.initialTenantId});
  final String? initialTenantId;
  @override
  State<_SupportListView> createState() => _SupportListViewState();
}

class _SupportListViewState extends State<_SupportListView> {
  bool _creating = false;
  SupportListBloc get _bloc => context.read<SupportListBloc>();
  List<SupportRecipient> get _recipients => _bloc.state.recipients;
  bool get _loadingRecipients => _bloc.state.loadingRecipients;
  bool get _busy => _creating || _bloc.state.busy;
  Future<void> _load({int? page}) => _bloc.ask(SupportListLoadRequested(page: page));

  Future<void> _create() async {
    final company = supportOwnerCompany(context);
    if (company == null || _busy) return;
    final bloc = _bloc;
    bloc.add(const SupportListClearErrorRequested());
    setState(() => _creating = true);
    try {
      final images = <SupportDraftImage>[];
      final selected = await showRecordForm(
        context,
        title: 'Gửi yêu cầu hỗ trợ',
        submitLabel: 'Gửi yêu cầu',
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
              for (final item in _recipients) item.tenantId: 'Hiệp hội: ${item.displayName}',
            },
          ),
          ..._requestFields,
        ],
        initial: {
          'recipientTenantId': _recipients.any((item) => item.tenantId == widget.initialTenantId)
              ? widget.initialTenantId
              : 'PLATFORM',
        },
        note:
            'BizConnect hỗ trợ tài khoản, hồ sơ và lỗi hệ thống. Hiệp hội hỗ trợ hội viên, hội phí, quyền lợi và sự kiện.',
      );
      if (selected == null || !mounted) return;
      final created = await bloc.ask(
        SupportListCreateRequested(
          CreateSupportRequest(
            textOf(selected, 'subject'),
            textOf(selected, 'description'),
            textOf(selected, 'recipientTenantId'),
          ),
          images,
        ),
      );
      if (!mounted || created == null) return;
      await context.push(supportRequestPath(created));
      if (mounted) await _load();
    } catch (error) {
      if (mounted) bloc.add(SupportListReportErrorRequested(error));
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<SupportListBloc, SupportListState>(
    builder: (context, state) => Scaffold(
      appBar: businessAppBar(
        context,
        AppBar(
          title: const Text('Hỗ trợ'),
          actions: [
            DHeaderPill(label: 'Gửi yêu cầu', onTap: _busy || _loadingRecipients ? null : _create),
          ],
        ),
      ),
      body: SupportInbox(
        state: state,
        companyAvailable: supportOwnerCompany(context) != null,
        onOpen: (id) async {
          await context.push(supportRequestPath(id));
          if (mounted) await _load();
        },
      ),
    ),
  );
}
