import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../../community/presentation/bloc/community_cubits.dart';
import '../../../community/presentation/widgets/community_widgets.dart';
import '../../data/networking_repository.dart';
import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';
import '../networking_paths.dart';
import 'company_name.dart';

const _introductionStatus = {
  'PROPOSED': ('Đề xuất', StatusTone.neutral),
  'SENT': ('Đã gửi', StatusTone.info),
  'ACCEPTED': ('Đã nhận lời', StatusTone.success),
  'DECLINED': ('Đã từ chối', StatusTone.neutral),
  'EXPIRED': ('Hết hạn', StatusTone.warning),
};

String _describe(AppFailure failure) => networkingMessage(failure, networkingCopy);

/// `Giới thiệu`: introductions received and sent between member businesses, and introducing two
/// businesses of the same association (as `/business/networking/introductions` on Web).
class IntroductionsPage extends StatefulWidget {
  const IntroductionsPage({super.key});

  @override
  State<IntroductionsPage> createState() => _IntroductionsPageState();
}

class _IntroductionsPageState extends State<IntroductionsPage> {
  String _status = '';

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Giới thiệu',
    child: (context, association) {
      final repository = context.read<NetworkingRepository>();
      final companyId = ownCompanyId(context);
      return BlocProvider(
        key: ValueKey('${association.tenantId}|$_status'),
        create: (_) =>
            PagedCubit<Json>((page) => repository.introductions(companyId, page, status: _status))
              ..refresh(),
        child: Builder(
          builder: (context) => Scaffold(
            appBar: AppBar(title: const Text('Giới thiệu')),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () async {
                final sent = await showModalBottomSheet<bool>(
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  builder: (_) => RepositoryProvider.value(
                    value: repository,
                    child: _SendIntroduction(companyId: companyId, tenantId: association.tenantId),
                  ),
                );
                if (sent == true && context.mounted) {
                  await context.read<PagedCubit<Json>>().refresh();
                }
              },
              label: const Text('Giới thiệu hai doanh nghiệp'),
            ),
            body: PagedListView<Json>(
              copy: networkingCopy,
              describe: _describe,
              emptyTitle: 'Chưa có lời giới thiệu nào',
              emptyMessage: 'Lời giới thiệu giữa các doanh nghiệp hội viên sẽ hiện ở đây.',
              header: Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s3),
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  itemHeight: null,
                  isDense: MediaQuery.textScalerOf(context).scale(14) <= 18,
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Trạng thái'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('Tất cả')),
                    for (final key in const ['SENT', 'ACCEPTED', 'DECLINED', 'EXPIRED'])
                      DropdownMenuItem(value: key, child: Text(_introductionStatus[key]!.$1)),
                  ],
                  onChanged: (value) => setState(() => _status = value ?? ''),
                ),
              ),
              itemBuilder: (context, item) => _IntroductionTile(
                item: item,
                companyId: companyId,
                tenantId: association.tenantId,
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _IntroductionTile extends StatefulWidget {
  const _IntroductionTile({required this.item, required this.companyId, required this.tenantId});
  final Json item;
  final String companyId;
  final String tenantId;

  @override
  State<_IntroductionTile> createState() => _IntroductionTileState();
}

class _IntroductionTileState extends State<_IntroductionTile> {
  bool _busy = false;
  String? _error;

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) setState(() => _error = _describe(communityFailure(error)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final own = widget.companyId.toLowerCase();
    final from = textOf(item, 'fromCompanyId');
    final to = textOf(item, 'toCompanyId');
    final recipient = to.toLowerCase() == own;
    final involved = recipient || from.toLowerCase() == own;
    final status = textOf(item, 'status');
    final label = _introductionStatus[status];
    final introducer = textOf(item, 'introducerId');
    final businessIntroducer = textOf(item, 'introducerType') == 'BUSINESS';
    final mine = businessIntroducer && introducer.toLowerCase() == own;
    final introducerName = introducer.toLowerCase() == from.toLowerCase()
        ? item['fromCompanyName']
        : introducer.toLowerCase() == to.toLowerCase()
        ? item['toCompanyName']
        : null;
    final repository = context.read<NetworkingRepository>();
    final cubit = context.read<PagedCubit<Json>>();
    return AppPanel(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                children: [
                  _Party(
                    id: from,
                    own: own,
                    tenantId: widget.tenantId,
                    name: item['fromCompanyName'],
                  ),
                  const Icon(Icons.arrow_forward_rounded, size: 16),
                  _Party(id: to, own: own, tenantId: widget.tenantId, name: item['toCompanyName']),
                ],
              ),
            ),
            StatusBadge(label: label?.$1 ?? status, tone: label?.$2 ?? StatusTone.neutral),
          ],
        ),
        Wrap(
          spacing: AppSpacing.s1,
          runSpacing: AppSpacing.s1,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Giới thiệu bởi:', style: AppTypography.caption),
            if (businessIntroducer && introducer.isNotEmpty)
              CompanyName(
                tenantId: widget.tenantId,
                companyId: introducer,
                name: introducerName is String ? introducerName : null,
                style: AppTypography.bodySemiBold,
              )
            else
              Text('Chưa có thông tin người giới thiệu', style: AppTypography.caption),
            if (mine) Text('(bạn giới thiệu)', style: AppTypography.caption),
          ],
        ),
        Text(when(DateTime.tryParse(textOf(item, 'createdAt'))), style: AppTypography.caption),
        if (textOf(item, 'message').isNotEmpty)
          Text(textOf(item, 'message'), style: AppTypography.bodyMedium),
        if (_error != null) InlineAlert(tone: AlertTone.danger, message: _error!),
        if (recipient && status == 'SENT') ...[
          FilledButton(
            onPressed: _busy
                ? null
                : () => _run(() async {
                    await repository.respondIntroduction(
                      widget.companyId,
                      textOf(item, 'introductionId'),
                      true,
                    );
                    await cubit.refresh();
                  }),
            child: const Text('Nhận lời giới thiệu'),
          ),
          OutlinedButton(
            onPressed: _busy
                ? null
                : () => _run(() async {
                    await repository.respondIntroduction(
                      widget.companyId,
                      textOf(item, 'introductionId'),
                      false,
                    );
                    await cubit.refresh();
                  }),
            child: const Text('Từ chối'),
          ),
        ],
        if (involved && status == 'ACCEPTED')
          OutlinedButton(
            onPressed: _busy
                ? null
                : () => _run(() async {
                    final Connection connection = await repository.requestConnection(
                      widget.companyId,
                      tenantId: widget.tenantId,
                      targetCompanyId: recipient ? from : to,
                      sourceType: 'INTRODUCTION',
                      sourceRefId: textOf(item, 'introductionId'),
                    );
                    if (context.mounted) {
                      await context.push(networkingConnectionPath(connection.connectionId));
                    }
                  }),
            child: const Text('Gửi lời mời kết nối từ lời giới thiệu'),
          ),
      ],
    );
  }
}

class _Party extends StatelessWidget {
  const _Party({required this.id, required this.own, required this.tenantId, this.name});
  final String id;
  final String own;
  final String tenantId;
  final Object? name;

  @override
  Widget build(BuildContext context) => id.toLowerCase() == own
      ? Text('Doanh nghiệp của bạn', style: AppTypography.bodySemiBold)
      : CompanyName(
          tenantId: tenantId,
          companyId: id,
          name: name is String ? name as String : null,
          style: AppTypography.bodySemiBold,
        );
}

/// Introduce this Company (or another member) to a business of the same association.
class _SendIntroduction extends StatefulWidget {
  const _SendIntroduction({required this.companyId, required this.tenantId});
  final String companyId;
  final String tenantId;

  @override
  State<_SendIntroduction> createState() => _SendIntroductionState();
}

class _SendIntroductionState extends State<_SendIntroduction> {
  bool _fromSelf = true;
  CompanyProfile? _from;
  CompanyProfile? _to;
  final _message = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final fromId = _fromSelf ? widget.companyId : _from?.companyId;
    final to = _to;
    if (fromId == null || to == null) {
      setState(() => _error = 'Chọn đủ hai doanh nghiệp.');
      return;
    }
    if (fromId.toLowerCase() == to.companyId.toLowerCase()) {
      setState(() => _error = 'Hai doanh nghiệp phải khác nhau.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<NetworkingRepository>().sendIntroduction(
        widget.companyId,
        tenantId: widget.tenantId,
        fromCompanyId: fromId,
        toCompanyId: to.companyId,
        message: _message.text.trim().isEmpty ? null : _message.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Đã gửi lời giới thiệu.')));
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = _describe(communityFailure(error));
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.all(AppSpacing.screen),
      children: [
        Text('Giới thiệu hai doanh nghiệp', style: AppTypography.titleMedium),
        const SizedBox(height: 6),
        Text(
          'Doanh nghiệp hội viên có thể giới thiệu hai doanh nghiệp trong cùng hiệp hội khi hiệp hội bật tính năng giới thiệu hội viên.',
          style: AppTypography.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.s4),
        DropdownButtonFormField<bool>(
          isExpanded: true,
          itemHeight: null,
          isDense: MediaQuery.textScalerOf(context).scale(14) <= 18,
          initialValue: _fromSelf,
          decoration: const InputDecoration(labelText: 'Bên được giới thiệu'),
          items: const [
            DropdownMenuItem(value: true, child: Text('Doanh nghiệp của tôi')),
            DropdownMenuItem(value: false, child: Text('Một doanh nghiệp khác trong hiệp hội')),
          ],
          onChanged: _busy ? null : (value) => setState(() => _fromSelf = value ?? true),
        ),
        if (!_fromSelf) ...[
          const SizedBox(height: AppSpacing.s3),
          _DirectoryPicker(
            label: 'Doanh nghiệp được giới thiệu',
            tenantId: widget.tenantId,
            value: _from,
            onChanged: (company) => setState(() => _from = company),
          ),
        ],
        const SizedBox(height: AppSpacing.s3),
        _DirectoryPicker(
          label: 'Giới thiệu tới',
          tenantId: widget.tenantId,
          value: _to,
          onChanged: (company) => setState(() => _to = company),
        ),
        const SizedBox(height: AppSpacing.s3),
        TextField(
          controller: _message,
          maxLength: 4000,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Lời nhắn (không bắt buộc)'),
        ),
        if (_error != null) InlineAlert(tone: AlertTone.danger, message: _error!),
        const SizedBox(height: AppSpacing.s3),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? 'Đang gửi…' : 'Gửi lời giới thiệu'),
        ),
      ],
    ),
  );
}

/// Searches this association's B2B directory (the only company list exposed to owners).
class _DirectoryPicker extends StatefulWidget {
  const _DirectoryPicker({
    required this.label,
    required this.tenantId,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final String tenantId;
  final CompanyProfile? value;
  final ValueChanged<CompanyProfile?> onChanged;

  @override
  State<_DirectoryPicker> createState() => _DirectoryPickerState();
}

class _DirectoryPickerState extends State<_DirectoryPicker> {
  final _query = TextEditingController();
  Future<List<CompanyProfile>>? _results;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _search() => setState(
    () => _results = context
        .read<NetworkingRepository>()
        .companies(widget.tenantId, 1, _query.text)
        .then((page) => page.items.take(10).toList()),
  );

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    if (value != null) {
      return Row(
        children: [
          Expanded(
            child: Text('${widget.label}: ${value.displayName}', style: AppTypography.bodySemiBold),
          ),
          TextButton(onPressed: () => widget.onChanged(null), child: const Text('Đổi')),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _query,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _search(),
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: 'Tìm doanh nghiệp trong hiệp hội',
            suffixIcon: IconButton(
              tooltip: 'Tìm',
              icon: const Icon(Icons.search_rounded),
              onPressed: _search,
            ),
          ),
        ),
        if (_results != null)
          FutureBuilder<List<CompanyProfile>>(
            future: _results,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: LinearProgressIndicator(),
                );
              }
              if (snapshot.hasError) {
                return InlineAlert(
                  tone: AlertTone.danger,
                  message: _describe(communityFailure(snapshot.error!)),
                );
              }
              final items = snapshot.data ?? const [];
              if (items.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('Không tìm thấy doanh nghiệp.', style: AppTypography.caption),
                );
              }
              return Column(
                children: [
                  for (final company in items)
                    ListTile(
                      dense: true,
                      title: Text(company.displayName),
                      trailing: const Icon(Icons.add_circle_outline),
                      onTap: () => widget.onChanged(company),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

const _kindLabels = {
  'INTRODUCTION': 'Lời giới thiệu',
  'CONNECTION_REQUEST': 'Yêu cầu kết nối',
  'CONNECTION_CONTEXT': 'Bối cảnh kết nối',
  'CONNECTION_TRANSITION': 'Thay đổi trạng thái kết nối',
  'MEETING_EVENT': 'Lịch hẹn',
};

/// `Lịch sử giao thương`: the Company's own B2B activity timeline (metadata only).
class InteractionHistoryPage extends StatelessWidget {
  const InteractionHistoryPage({super.key});

  String? _linkFor(String kind, String resourceId) => switch (kind) {
    'MEETING_EVENT' => networkingMeetingPath(resourceId),
    'CONNECTION_REQUEST' ||
    'CONNECTION_CONTEXT' ||
    'CONNECTION_TRANSITION' => networkingConnectionPath(resourceId),
    'INTRODUCTION' => networkingIntroductionsPath,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final repository = context.read<NetworkingRepository>();
    final companyId = ownCompanyId(context);
    return BlocProvider(
      create: (_) =>
          PagedCubit<Json>((page) => repository.interactions(companyId, page))..refresh(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Lịch sử giao thương')),
        body: PagedListView<Json>(
          copy: networkingCopy,
          describe: _describe,
          emptyTitle: 'Chưa có hoạt động giao thương',
          emptyMessage: 'Kết nối, lịch hẹn và lời giới thiệu của doanh nghiệp sẽ hiện ở đây.',
          itemBuilder: (context, entry) {
            final kind = textOf(entry, 'kind');
            final status = textOf(entry, 'status');
            final link = _linkFor(kind, textOf(entry, 'resourceId'));
            return NavRow(
              icon: switch (kind) {
                'MEETING_EVENT' => Icons.event_outlined,
                'INTRODUCTION' => Icons.handshake_outlined,
                _ => Icons.link_rounded,
              },
              title:
                  '${_kindLabels[kind] ?? kind}${status.isEmpty ? '' : ' · ${statusLabel(status)}'}',
              subtitle: when(DateTime.tryParse(textOf(entry, 'occurredAt'))),
              onTap: link == null ? null : () => context.push(link),
            );
          },
        ),
      ),
    );
  }
}
