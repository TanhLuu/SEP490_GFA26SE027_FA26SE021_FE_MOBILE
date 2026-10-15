import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../community/domain/community_messages.dart';
import '../../../community/presentation/bloc/community_cubits.dart';
import '../../../community/presentation/widgets/community_widgets.dart';
import '../../data/networking_repository.dart';
import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';
import '../bloc/networking_cubits.dart';
import '../networking_paths.dart';
import 'company_name.dart';

class ConnectionListPage extends StatelessWidget {
  const ConnectionListPage({super.key});

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Kết nối',
    child: (context, association) {
      final own = ownCompanyId(context);
      return BlocProvider(
        create: (_) => PagedCubit<Connection>(
          (page) => context.read<NetworkingRepository>().connections(own, page),
        )..refresh(),
        child: Scaffold(
          appBar: AppBar(title: const Text('Kết nối doanh nghiệp')),
          body: PagedListView<Connection>(
            copy: networkingCopy,
            describe: networkingMessage,
            emptyTitle: 'Chưa có kết nối',
            emptyMessage:
                'Tìm doanh nghiệp trong danh bạ hoặc phản hồi bài đăng B2B để bắt đầu kết nối.',
            itemBuilder: (context, connection) => Card(
              child: ListTile(
                title: CompanyName(
                  tenantId: association.tenantId,
                  companyId: connection.counterpartOf(own),
                ),
                subtitle: Text(
                  '${connectionStatusLabels[connection.status] ?? connection.status} · '
                  '${connection.incomingFor(own) ? 'Lời mời nhận được' : 'Lời mời đã gửi'}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(networkingConnectionPath(connection.connectionId)),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Connection detail for participants only (the Backend returns 404 to anyone else).
class ConnectionDetailPage extends StatelessWidget {
  const ConnectionDetailPage({super.key, required this.connectionId});
  final String connectionId;

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Kết nối',
    child: (context, association) => BlocProvider(
      create: (_) => ConnectionDetailCubit(
        context.read<NetworkingRepository>(),
        ownCompanyId(context),
        connectionId,
      )..load(),
      child: BlocBuilder<ConnectionDetailCubit, ConnectionDetailState>(
        builder: (context, state) {
          final detail = state.detail;
          if (detail == null) {
            return Scaffold(
              appBar: AppBar(title: const Text('Kết nối')),
              body: ListView(
                padding: const EdgeInsets.all(AppSpacing.screen),
                children: [
                  if (state.loading) const LinearProgressIndicator(),
                  if (state.failure != null)
                    FailureNotice(
                      failure: state.failure!,
                      message: networkingMessage(
                        state.failure!,
                        const CommunityCopy(
                          notFound:
                              'Không tìm thấy kết nối, hoặc doanh nghiệp của bạn không tham gia kết nối này.',
                        ),
                      ),
                      onRetry: context.read<ConnectionDetailCubit>().load,
                    ),
                ],
              ),
            );
          }
          final counterpart = detail.connection.counterpartOf(ownCompanyId(context));
          return DefaultTabController(
            length: 4,
            child: Scaffold(
              appBar: AppBar(
                title: CompanyName(tenantId: association.tenantId, companyId: counterpart),
                bottom: const TabBar(
                  isScrollable: true,
                  tabs: [
                    Tab(text: 'Tổng quan'),
                    Tab(text: 'Trao đổi riêng'),
                    Tab(text: 'Lịch hẹn'),
                    Tab(text: 'Kết quả'),
                  ],
                ),
              ),
              body: TabBarView(
                children: [
                  _Overview(state: state),
                  _ConversationTab(connection: detail.connection),
                  _MeetingTab(detail: detail),
                  _OutcomesTab(connection: detail.connection),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _Overview extends StatefulWidget {
  const _Overview({required this.state});
  final ConnectionDetailState state;

  @override
  State<_Overview> createState() => _OverviewState();
}

class _OverviewState extends State<_Overview> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _run(String command, {String? confirmTitle, String? confirmMessage}) async {
    final cubit = context.read<ConnectionDetailCubit>();
    if (confirmTitle != null) {
      final confirmed = await showConfirmSheet(
        context,
        title: confirmTitle,
        message: confirmMessage ?? '',
        confirmLabel: 'Xác nhận',
      );
      if (!confirmed) return;
    }
    final reason = _reason.text.trim();
    await cubit.transition(command, reason: reason.isEmpty ? null : reason);
    _reason.clear();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final connection = state.detail!.connection;
    final own = ownCompanyId(context);
    final incoming = connection.incomingFor(own);
    final pending = connection.status == 'PENDING';
    final connected = connection.status == 'CONNECTED';
    return RefreshIndicator(
      onRefresh: context.read<ConnectionDetailCubit>().load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          if (state.loading || state.busy) const LinearProgressIndicator(),
          StatusChip(connectionStatusLabels[connection.status] ?? connection.status),
          Text(incoming ? 'Đối tác gửi lời mời kết nối.' : 'Doanh nghiệp của bạn gửi lời mời.'),
          Text('Gửi lúc ${when(connection.requestedAt)}', style: AppTypography.caption),
          if (connection.connectedAt != null)
            Text('Kết nối lúc ${when(connection.connectedAt)}', style: AppTypography.caption),
          if (state.actionFailure != null)
            InlineAlert(tone: AlertTone.danger, message: networkingMessage(state.actionFailure!)),
          if (pending || connected) ...[
            const SizedBox(height: AppSpacing.s3),
            TextField(
              controller: _reason,
              maxLength: 4000,
              decoration: const InputDecoration(labelText: 'Lý do (không bắt buộc)'),
            ),
          ],
          if (pending && incoming) ...[
            LoadingButton(
              label: 'Chấp nhận kết nối',
              loading: state.busy,
              onPressed: () => _run('accept'),
            ),
            const SizedBox(height: AppSpacing.s2),
            OutlinedButton(
              onPressed: state.busy ? null : () => _run('decline'),
              child: const Text('Từ chối'),
            ),
          ],
          if (connected)
            OutlinedButton(
              onPressed: state.busy
                  ? null
                  : () => _run(
                      'close',
                      confirmTitle: 'Kết thúc kết nối?',
                      confirmMessage:
                          'Cuộc trò chuyện riêng sẽ đóng; hai bên không thể nhắn tin tiếp.',
                    ),
              child: const Text('Kết thúc kết nối'),
            ),
          if (pending || connected)
            TextButton(
              onPressed: state.busy
                  ? null
                  : () => _run(
                      'block',
                      confirmTitle: 'Chặn doanh nghiệp này?',
                      confirmMessage: 'Kết nối bị chặn không thể mở lại theo quy định hiện tại.',
                    ),
              child: const Text('Chặn'),
            ),
          const SizedBox(height: AppSpacing.s4),
          const Text('Lịch sử trạng thái', style: AppTypography.titleSmall),
          for (final entry in state.detail!.history)
            ListTile(
              dense: true,
              title: Text(
                '${entry.fromStatus == null ? '' : '${connectionStatusLabels[entry.fromStatus] ?? entry.fromStatus} → '}'
                '${connectionStatusLabels[entry.toStatus] ?? entry.toStatus}',
              ),
              subtitle: Text([when(entry.occurredAt), ?entry.reason].join(' · ')),
            ),
        ],
      ),
    );
  }
}

// ── Private conversation ───────────────────────────────────────────────────────────────

class _ConversationTab extends StatelessWidget {
  const _ConversationTab({required this.connection});
  final Connection connection;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ConversationCubit(
      context.read<NetworkingRepository>(),
      ownCompanyId(context),
      connection.connectionId,
    )..load(),
    child: _ConversationView(live: connection.status == 'CONNECTED'),
  );
}

class _ConversationView extends StatefulWidget {
  const _ConversationView({required this.live});
  final bool live;

  @override
  State<_ConversationView> createState() => _ConversationViewState();
}

class _ConversationViewState extends State<_ConversationView> {
  final _draft = TextEditingController();

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<ConversationCubit, ConversationState>(
    builder: (context, state) {
      final cubit = context.read<ConversationCubit>();
      final own = ownCompanyId(context);
      return Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.screen),
              children: [
                const InlineAlert(
                  message:
                      'Chỉ người đại diện của hai doanh nghiệp trong kết nối xem được nội dung. Quản trị hiệp hội và nền tảng không xem được tin nhắn.',
                ),
                if (state.loading) const LinearProgressIndicator(),
                if (state.failure != null)
                  FailureNotice(
                    failure: state.failure!,
                    message: networkingMessage(state.failure!, networkingCopy),
                    onRetry: cubit.load,
                  ),
                if (!state.loading && state.conversation == null && state.failure == null)
                  widget.live
                      ? Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.s4),
                          child: LoadingButton(
                            label: 'Bắt đầu trao đổi',
                            loading: state.sending,
                            onPressed: cubit.open,
                          ),
                        )
                      : const Text('Chỉ trao đổi được khi hai doanh nghiệp đang kết nối.'),
                if (state.conversation != null && state.messages.isEmpty && !state.loading)
                  const EmptyNotice(title: 'Chưa có tin nhắn', message: 'Gửi lời chào để bắt đầu.'),
                for (final message in state.messages)
                  _Bubble(message: message, mine: message.sentBy(own)),
                if (state.actionFailure != null)
                  InlineAlert(
                    tone: AlertTone.danger,
                    message: networkingMessage(state.actionFailure!),
                  ),
                const SizedBox(height: AppSpacing.s2),
                const Text(
                  'Tin nhắn cập nhật định kỳ. Trạng thái đã đọc của đối tác và tệp đính kèm chưa được hệ thống cung cấp.',
                  style: AppTypography.caption,
                ),
              ],
            ),
          ),
          if (state.conversation != null && widget.live)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s2),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _draft,
                        minLines: 1,
                        maxLines: 4,
                        decoration: const InputDecoration(labelText: 'Tin nhắn'),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Gửi',
                      icon: const Icon(Icons.send),
                      onPressed: state.sending
                          ? null
                          : () async {
                              if (await cubit.send(_draft.text)) _draft.clear();
                            },
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.mine});
  final ChatMessage message;
  final bool mine;

  @override
  Widget build(BuildContext context) => Align(
    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
    child: Card(
      color: mine ? Theme.of(context).colorScheme.primaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message.deleted ? 'Tin nhắn đã bị xóa.' : message.content),
            if (message.attachmentCount > 0)
              Text(
                '${message.attachmentCount} tệp đính kèm (chưa hỗ trợ)',
                style: AppTypography.caption,
              ),
            Text(
              '${mine ? 'Bạn' : 'Đối tác'} · ${when(message.sentAt)}'
              '${!mine && message.readAt != null ? ' · Đã đọc' : ''}',
              style: AppTypography.caption,
            ),
          ],
        ),
      ),
    ),
  );
}

// ── Meeting proposal ───────────────────────────────────────────────────────────────────

class _MeetingTab extends StatelessWidget {
  const _MeetingTab({required this.detail});
  final ConnectionDetail detail;

  @override
  Widget build(BuildContext context) {
    if (detail.connection.status != 'CONNECTED') {
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          const Text('Chỉ đặt lịch hẹn khi hai doanh nghiệp đang kết nối.'),
          TextButton(
            onPressed: () => context.push(networkingMeetingsPath),
            child: const Text('Xem tất cả lịch hẹn'),
          ),
        ],
      );
    }
    return BlocProvider(
      create: (_) =>
          MeetingProposalCubit(context.read<NetworkingRepository>(), ownCompanyId(context), detail)
            ..load(),
      child: const MeetingProposalForm(),
    );
  }
}

class MeetingProposalForm extends StatefulWidget {
  const MeetingProposalForm({super.key});

  @override
  State<MeetingProposalForm> createState() => _MeetingProposalFormState();
}

class _MeetingProposalFormState extends State<MeetingProposalForm> {
  final _title = TextEditingController();
  final _place = TextEditingController();
  String _type = 'ONLINE';
  DateTime? _start;
  Duration _length = const Duration(hours: 1);
  Set<String>? _invited;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _place.dispose();
    super.dispose();
  }

  Future<void> _pickStart() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      initialDate: _start ?? now.add(const Duration(days: 1)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (time == null) return;
    setState(() => _start = DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  void _submit(List<String> candidates) {
    final invited = (_invited ?? candidates.toSet()).toList();
    final start = _start;
    final place = _place.text.trim();
    String? error;
    if (_title.text.trim().isEmpty) {
      error = 'Nhập tiêu đề lịch hẹn.';
    } else if (start == null || !start.isAfter(DateTime.now())) {
      error = 'Chọn thời gian bắt đầu ở tương lai.';
    } else if (_type == 'ONLINE' && !RegExp(r'^https?://\S+$').hasMatch(place)) {
      error = 'Nhập đường dẫn họp trực tuyến (http/https).';
    } else if (_type == 'OFFLINE' && place.isEmpty) {
      error = 'Nhập địa điểm gặp.';
    } else if (invited.isEmpty) {
      error = 'Chọn ít nhất một người đại diện của đối tác.';
    }
    setState(() => _error = error);
    if (error != null) return;
    context.read<MeetingProposalCubit>().submit(
      tenantId: context.read<CommunityScopeCubit>().state.current?.tenantId,
      title: _title.text.trim(),
      meetingType: _type,
      startsAt: start!,
      endsAt: start.add(_length),
      invited: invited,
      meetingUrl: _type == 'ONLINE' ? place : null,
      locationText: _type == 'OFFLINE' ? place : null,
    );
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<MeetingProposalCubit, MeetingProposalState>(
    listenWhen: (previous, current) => current.createdMeetingId != previous.createdMeetingId,
    listener: (context, state) {
      final id = state.createdMeetingId;
      if (id != null) context.push(networkingMeetingPath(id));
    },
    builder: (context, state) {
      final invited = _invited ?? state.candidates.toSet();
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          if (state.loading) const LinearProgressIndicator(),
          const Text(
            'Bạn được tự động thêm vào lịch hẹn. Lịch hẹn được xác nhận khi đại diện cả hai doanh nghiệp đồng ý.',
            style: AppTypography.caption,
          ),
          TextField(
            controller: _title,
            maxLength: 250,
            decoration: const InputDecoration(labelText: 'Tiêu đề *'),
          ),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'ONLINE', label: Text('Trực tuyến')),
              ButtonSegment(value: 'OFFLINE', label: Text('Trực tiếp')),
            ],
            selected: {_type},
            onSelectionChanged: (value) => setState(() => _type = value.first),
          ),
          TextField(
            controller: _place,
            decoration: InputDecoration(
              labelText: _type == 'ONLINE' ? 'Đường dẫn họp' : 'Địa điểm',
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(_start == null ? 'Chọn thời gian bắt đầu' : 'Bắt đầu: ${when(_start)}'),
            trailing: const Icon(Icons.schedule),
            onTap: _pickStart,
          ),
          DropdownButtonFormField<int>(
            initialValue: _length.inMinutes,
            decoration: const InputDecoration(labelText: 'Thời lượng'),
            items: const [
              DropdownMenuItem(value: 30, child: Text('30 phút')),
              DropdownMenuItem(value: 60, child: Text('1 giờ')),
              DropdownMenuItem(value: 120, child: Text('2 giờ')),
            ],
            onChanged: (value) => setState(() => _length = Duration(minutes: value ?? 60)),
          ),
          const SizedBox(height: AppSpacing.s3),
          const Text('Mời đại diện đối tác', style: AppTypography.bodySemiBold),
          if (!state.loading && state.candidates.isEmpty)
            const InlineAlert(
              tone: AlertTone.warning,
              message:
                  'Chưa xác định được người đại diện của đối tác: hệ thống chưa có danh bạ người đại diện. Người đại diện chỉ được biết khi họ đã phản hồi kết nối hoặc nhắn tin — hãy trao đổi trước rồi quay lại đặt lịch.',
            ),
          for (final accountId in state.candidates)
            CheckboxListTile(
              value: invited.contains(accountId),
              title: Text(
                state.candidateNames[accountId.toLowerCase()] ?? 'Người đại diện chưa có tên',
              ),
              subtitle: const Text('Đã phản hồi kết nối hoặc nhắn tin với doanh nghiệp bạn'),
              onChanged: (checked) => setState(() {
                final next = {...invited};
                checked == true ? next.add(accountId) : next.remove(accountId);
                _invited = next;
              }),
            ),
          if (_error != null) InlineAlert(tone: AlertTone.danger, message: _error!),
          if (state.failure != null)
            InlineAlert(tone: AlertTone.danger, message: networkingMessage(state.failure!)),
          const SizedBox(height: AppSpacing.s2),
          LoadingButton(
            label: 'Gửi đề xuất lịch hẹn',
            loading: state.submitting,
            onPressed: state.candidates.isEmpty ? null : () => _submit(state.candidates),
          ),
        ],
      );
    },
  );
}

// ── Outcomes ───────────────────────────────────────────────────────────────────────────

class _OutcomesTab extends StatelessWidget {
  const _OutcomesTab({required this.connection});
  final Connection connection;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => OutcomesCubit(
      context.read<NetworkingRepository>(),
      ownCompanyId(context),
      connection.connectionId,
    )..load(),
    child: _OutcomesView(
      canReport: connection.status == 'CONNECTED' || connection.status == 'CLOSED',
    ),
  );
}

class _OutcomesView extends StatefulWidget {
  const _OutcomesView({required this.canReport});
  final bool canReport;

  @override
  State<_OutcomesView> createState() => _OutcomesViewState();
}

class _OutcomesViewState extends State<_OutcomesView> {
  final _summary = TextEditingController();
  final _comment = TextEditingController();
  String _type = 'FOLLOW_UP';

  @override
  void dispose() {
    _summary.dispose();
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<OutcomesCubit, OutcomesState>(
    builder: (context, state) {
      final cubit = context.read<OutcomesCubit>();
      final own = ownCompanyId(context);
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          if (state.loading || state.busy) const LinearProgressIndicator(),
          if (state.failure != null)
            FailureNotice(
              failure: state.failure!,
              message: networkingMessage(state.failure!, networkingCopy),
              onRetry: cubit.load,
            ),
          if (!state.loading && state.outcomes.isEmpty && state.failure == null)
            const Text('Chưa có kết quả nào được ghi nhận.'),
          for (final outcome in state.outcomes)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${outcomeTypeLabels[outcome.outcomeType] ?? outcome.outcomeType} · '
                      '${outcome.reportedBy(own) ? 'Bạn ghi nhận' : 'Đối tác ghi nhận'}',
                      style: AppTypography.bodySemiBold,
                    ),
                    if (outcome.summary != null) Text(outcome.summary!),
                    Text(
                      outcome.bilaterallyConfirmed
                          ? 'Hai bên đã xác nhận'
                          : outcome.counterpartyStatus == null
                          ? 'Chờ phản hồi'
                          : outcomeResponseLabels[outcome.counterpartyStatus] ??
                                outcome.counterpartyStatus!,
                      style: AppTypography.caption,
                    ),
                    if (!outcome.reportedBy(own) && !outcome.answeredBy(own)) ...[
                      TextField(
                        controller: _comment,
                        decoration: const InputDecoration(
                          labelText: 'Ghi chú (bắt buộc khi không đồng ý)',
                        ),
                      ),
                      Wrap(
                        spacing: AppSpacing.s2,
                        children: [
                          for (final status in ['CONFIRMED', 'ACKNOWLEDGED', 'DISPUTED'])
                            OutlinedButton(
                              onPressed: state.busy
                                  ? null
                                  : () async {
                                      if (await cubit.respond(
                                        outcome.outcomeId,
                                        status,
                                        _comment.text,
                                      )) {
                                        _comment.clear();
                                      }
                                    },
                              child: Text(outcomeResponseLabels[status]!),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          if (state.actionFailure != null)
            InlineAlert(tone: AlertTone.danger, message: networkingMessage(state.actionFailure!)),
          if (widget.canReport) ...[
            const SizedBox(height: AppSpacing.s4),
            const Text('Ghi nhận kết quả', style: AppTypography.titleSmall),
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Kết quả'),
              items: [
                for (final entry in outcomeTypeLabels.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged: (value) => setState(() => _type = value ?? _type),
            ),
            TextField(
              controller: _summary,
              maxLength: 10000,
              maxLines: 3,
              minLines: 1,
              decoration: const InputDecoration(labelText: 'Tóm tắt (không bắt buộc)'),
            ),
            LoadingButton(
              label: 'Ghi nhận kết quả',
              loading: state.busy,
              onPressed: () async {
                if (await cubit.report(_type, _summary.text)) _summary.clear();
              },
            ),
          ],
        ],
      );
    },
  );
}
