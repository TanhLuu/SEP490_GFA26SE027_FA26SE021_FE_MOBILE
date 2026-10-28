import '../../../../core/utils/date_format.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../widgets/chat_attachments.dart';

export 'connection_list_page.dart';

/// Connection detail for participants only (the Backend returns 404 to anyone else).
class ConnectionDetailPage extends StatelessWidget {
  const ConnectionDetailPage({super.key, required this.connectionId, this.openMeeting = false});
  final String connectionId;
  final bool openMeeting;

  @override
  Widget build(BuildContext context) => BlocBuilder<CommunityScopeCubit, CommunityScopeState>(
    builder: (context, scope) => BlocProvider(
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
          return _ConnectionWorkspace(
            key: ValueKey(connectionId),
            detail: detail,
            openMeeting: openMeeting,
          );
        },
      ),
    ),
  );
}

class _ConnectionWorkspace extends StatefulWidget {
  const _ConnectionWorkspace({super.key, required this.detail, required this.openMeeting});
  final ConnectionDetail detail;
  final bool openMeeting;
  @override
  State<_ConnectionWorkspace> createState() => _ConnectionWorkspaceState();
}

class _ConnectionWorkspaceState extends State<_ConnectionWorkspace> {
  @override
  void initState() {
    super.initState();
    if (widget.openMeeting) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showDetails(meeting: true);
      });
    }
  }

  void _showDetails({bool meeting = false}) {
    final cubit = context.read<ConnectionDetailCubit>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => BlocProvider.value(
        value: cubit,
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * .85,
          child: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          meeting ? 'Đặt lịch hẹn' : 'Thông tin kết nối',
                          style: AppTypography.bodySemiBold,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Đóng',
                        onPressed: () => Navigator.pop(sheetContext),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: BlocBuilder<ConnectionDetailCubit, ConnectionDetailState>(
                    builder: (context, state) {
                      if (state.detail == null) return const SizedBox.shrink();
                      return meeting ? _MeetingTab(detail: state.detail!) : _Overview(state: state);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final connection = widget.detail.connection;
    final own = ownCompanyId(context);
    final tenant = context.watch<CommunityScopeCubit>().state.current?.tenantId ?? '';
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DefaultTextStyle.merge(
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              child: CompanyName(
                tenantId: tenant,
                companyId: connection.counterpartOf(own),
                name: connection.counterpartName(own),
              ),
            ),
            Text(
              connectionStatusLabels[connection.status] ?? connection.status,
              style: AppTypography.caption.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Đặt lịch hẹn',
            icon: const Icon(Icons.event_available_outlined),
            onPressed: () => _showDetails(meeting: true),
          ),
          IconButton(
            tooltip: 'Thông tin kết nối',
            icon: const Icon(Icons.info_outline),
            onPressed: _showDetails,
          ),
        ],
      ),
      body: _ConversationTab(connection: connection),
    );
  }
}

// Close a contextual sheet before navigating, without leaving it over the destination.
void _openFromSheet(BuildContext context, String path) {
  final router = GoRouter.of(context);
  if (ModalRoute.of(context) is PopupRoute) Navigator.of(context).pop();
  router.push(path);
}

class _Overview extends StatefulWidget {
  const _Overview({required this.state});
  final ConnectionDetailState state;

  @override
  State<_Overview> createState() => _OverviewState();
}

class _OverviewState extends State<_Overview> {
  Future<void> _run(String command, {String? confirmTitle, String? confirmMessage}) async {
    final cubit = context.read<ConnectionDetailCubit>();
    final tenantId = context.read<CommunityScopeCubit>().state.current?.tenantId;
    if (confirmTitle != null) {
      final confirmed = await showConfirmSheet(
        context,
        title: confirmTitle,
        message: confirmMessage ?? '',
        confirmLabel: 'Xác nhận',
      );
      if (!confirmed) return;
    }
    await cubit.transition(command, tenantId: tenantId);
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
          if (connection.status == 'UNAVAILABLE')
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.s3),
              child: Text('Hiện không thể tiếp tục trao đổi với doanh nghiệp này.'),
            ),
          Text(incoming ? 'Đối tác gửi lời mời kết nối.' : 'Doanh nghiệp của bạn gửi lời mời.'),
          Text('Gửi lúc ${when(connection.requestedAt)}', style: AppTypography.caption),
          if (connection.partnerIndustries.isNotEmpty)
            Text('Ngành nghề: ${connection.partnerIndustries.join(', ')}'),
          if (connection.requestMessage?.isNotEmpty == true)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s3),
              child: Text(connection.requestMessage!),
            ),
          if (connection.connectedAt != null)
            Text('Lần đầu kết nối ${when(connection.connectedAt)}', style: AppTypography.caption),
          if (state.detail!.contexts.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s3),
            Text('Bối cảnh kết nối', style: AppTypography.titleSmall),
            for (final item in state.detail!.contexts)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(switch (item.sourceType) {
                  'DIRECT' => 'Kết nối trực tiếp',
                  'BUSINESS_NEED' => 'Từ bài đăng B2B',
                  'BUSINESS_CARD' => 'Từ danh thiếp',
                  'INTRODUCTION' => 'Từ lời giới thiệu',
                  'AI_RECOMMENDATION' => 'Từ gợi ý AI',
                  _ => item.sourceType,
                }),
                subtitle: Text(when(item.createdAt)),
                trailing: item.sourceType == 'BUSINESS_NEED' && item.sourceRefId != null
                    ? TextButton(
                        onPressed: () =>
                            _openFromSheet(context, networkingNeedPath(item.sourceRefId!)),
                        child: const Text('Xem bài đăng'),
                      )
                    : null,
              ),
          ],
          if (state.actionFailure != null)
            InlineAlert(tone: AlertTone.danger, message: networkingMessage(state.actionFailure!)),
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
          if (pending && !incoming)
            OutlinedButton(
              onPressed: state.busy ? null : () => _run('withdraw'),
              child: const Text('Rút lời mời'),
            ),
          if (connection.status == 'BLOCKED' &&
              connection.blockedByCompanyId?.toLowerCase() == own.toLowerCase())
            OutlinedButton(
              onPressed: state.busy ? null : () => _run('unblock'),
              child: const Text('Bỏ chặn'),
            ),
          if (['CANCELLED', 'DECLINED', 'CLOSED'].contains(connection.status))
            OutlinedButton(
              onPressed: state.busy
                  ? null
                  : () => _run(
                      'request-again',
                      confirmTitle: 'Gửi lại lời mời?',
                      confirmMessage:
                          'Cần còn quyền giao thương tại hiệp hội đang chọn và đáp ứng thời gian chờ chống làm phiền.',
                    ),
              child: const Text('Gửi lại lời mời'),
            ),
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
                      confirmMessage:
                          'Hai bên không thể gửi tin nhắn. Cuộc trò chuyện vẫn được giữ. Khi bỏ chặn, kết nối sẽ kết thúc; muốn nhắn lại cần gửi và chấp nhận lời mời mới.',
                    ),
              child: const Text('Chặn'),
            ),
          const SizedBox(height: AppSpacing.s3),
          OutlinedButton.icon(
            onPressed: () =>
                _openFromSheet(context, networkingCompanyPath(connection.counterpartOf(own))),
            icon: const Icon(Icons.business_outlined),
            label: const Text('Hồ sơ đối tác'),
          ),
          const SizedBox(height: AppSpacing.s3),
          Text(
            'Nội dung tin nhắn chỉ dành cho người đại diện của hai doanh nghiệp.',
            style: AppTypography.caption,
          ),
          const SizedBox(height: AppSpacing.s4),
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
    child: _ConversationView(connection: connection),
  );
}

class _ConversationView extends StatefulWidget {
  const _ConversationView({required this.connection});
  final Connection connection;
  bool get live => connection.status == 'CONNECTED';

  @override
  State<_ConversationView> createState() => _ConversationViewState();
}

class _ConversationViewState extends State<_ConversationView> with WidgetsBindingObserver {
  final _draft = TextEditingController();
  final _scroll = ScrollController();
  final _inputFocus = FocusNode();
  bool _newMessages = false;
  bool _followingLatest = true;
  bool _picking = false;
  String? _attachmentError;
  final List<ChatDraftFile> _files = [];
  bool _forceScroll = false;
  bool get _nearBottom => !_scroll.hasClients || _scroll.position.extentAfter < 80;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scroll.addListener(_onScroll);
  }

  void _onScroll() {
    _followingLatest = _nearBottom;
    if (_newMessages && _nearBottom) setState(() => _newMessages = false);
  }

  void _toLatest() {
    _followingLatest = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
      if (_newMessages) setState(() => _newMessages = false);
    });
  }

  @override
  void didChangeMetrics() {
    if (_nearBottom) _toLatest();
  }

  Future<void> _send() async {
    final cubit = context.read<ConversationCubit>();
    if (!widget.live || cubit.state.sending || (_draft.text.trim().isEmpty && _files.isEmpty)) {
      return;
    }
    final content = _draft.text;
    _forceScroll = true;
    final files = List<ChatDraftFile>.of(_files);
    if (await cubit.send(content, files: files)) {
      if (!mounted) return;
      if (_draft.text == content) _draft.clear();
      setState(() => _files.removeWhere(files.contains));
      _forceScroll = false;
      _toLatest();
    } else if (mounted) {
      _forceScroll = false;
      context.read<ConnectionDetailCubit>().load();
    }
  }

  Future<void> _pick(String kind) async {
    if (_picking || context.read<ConversationCubit>().state.sending) return;
    if (_files.length >= 5) {
      setState(() => _attachmentError = 'Mỗi tin nhắn tối đa 5 tệp.');
      return;
    }
    setState(() {
      _picking = true;
      _attachmentError = null;
    });
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: kind == 'image'
            ? ChatFilePolicy.imageExtensions
            : ChatFilePolicy.documentExtensions,
      );
      if (file == null || !mounted) return;
      final invalid = ChatFilePolicy.validate(file.name, await file.length() ?? 0);
      if (invalid != null) throw StateError(invalid);
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      final changed = ChatFilePolicy.validate(file.name, bytes.length);
      if (changed != null) throw StateError(changed);
      setState(() => _files.add(ChatDraftFile(file.name, bytes)));
    } catch (error) {
      if (mounted) {
        setState(
          () => _attachmentError = error is StateError
              ? error.message.toString()
              : 'Không đọc được tệp. Vui lòng chọn lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  KeyEventResult _onInputKey(FocusNode node, KeyEvent event) {
    if (event.logicalKey != LogicalKeyboardKey.enter &&
        event.logicalKey != LogicalKeyboardKey.numpadEnter) {
      return KeyEventResult.ignored;
    }
    if (_draft.value.composing.isValid) return KeyEventResult.ignored;
    if (HardwareKeyboard.instance.isShiftPressed) {
      if (event is KeyDownEvent) {
        final value = _draft.value;
        final selection = value.selection;
        final start = selection.isValid ? selection.start : value.text.length;
        final end = selection.isValid ? selection.end : value.text.length;
        _draft.value = TextEditingValue(
          text: value.text.replaceRange(start, end, '\n'),
          selection: TextSelection.collapsed(offset: start + 1),
        );
      }
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent) _send();
    return KeyEventResult.handled;
  }

  @override
  void didUpdateWidget(covariant _ConversationView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.live && widget.live) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<ConversationCubit>().load();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _draft.dispose();
    _scroll.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  String? _latestId;

  @override
  Widget build(BuildContext context) => BlocConsumer<ConversationCubit, ConversationState>(
    listener: (context, state) {
      if (state.messages.isEmpty) return;
      final latest = state.messages.last.messageId;
      if (_latestId == latest) return;
      if (_latestId == null || _nearBottom || _forceScroll) {
        _toLatest();
      } else {
        setState(() => _newMessages = true);
      }
      _latestId = latest;
      _forceScroll = false;
    },
    builder: (context, state) {
      final cubit = context.read<ConversationCubit>();
      final own = ownCompanyId(context);
      final detail = context.watch<ConnectionDetailCubit>().state;
      final blockedByMe =
          widget.connection.status == 'BLOCKED' &&
          widget.connection.blockedByCompanyId?.toLowerCase() == own.toLowerCase();
      final pending = widget.connection.status == 'PENDING';
      final incoming = widget.connection.incomingFor(own);
      final canRequest = ['CLOSED', 'CANCELLED', 'DECLINED'].contains(widget.connection.status);
      final tenant = context.watch<CommunityScopeCubit>().state.current?.tenantId;
      Future<void> transition(String command) =>
          context.read<ConnectionDetailCubit>().transition(command, tenantId: tenant);
      return Column(
        children: [
          if (state.conversation != null && state.messages.isNotEmpty)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                icon: const Icon(Icons.delete_outline),
                label: const Text('Xóa lịch sử trò chuyện'),
                onPressed: state.sending
                    ? null
                    : () async {
                        final confirmed = await showConfirmSheet(
                          context,
                          title: 'Xóa lịch sử trò chuyện ở phía bạn?',
                          message:
                              'Toàn bộ lịch sử hiện có sẽ không còn hiển thị với tài khoản của bạn. Đối tác vẫn giữ lịch sử. Bạn vẫn kết nối và nhận tin nhắn mới.',
                          confirmLabel: 'Xóa lịch sử',
                        );
                        if (confirmed && context.mounted) await cubit.clearHistory();
                      },
              ),
            ),
          Expanded(
            child: ColoredBox(
              color: Theme.of(context).colorScheme.surfaceContainerLowest,
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s3,
                  vertical: AppSpacing.screen,
                ),
                children: [
                  if (state.loading) const LinearProgressIndicator(),
                  if (state.hasMore)
                    TextButton(
                      onPressed: state.loadingOlder || state.loading || state.sending
                          ? null
                          : () async {
                              final offset = _scroll.hasClients ? _scroll.offset : 0.0;
                              final extent = _scroll.hasClients
                                  ? _scroll.position.maxScrollExtent
                                  : 0.0;
                              await cubit.loadOlder();
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (mounted && _scroll.hasClients) {
                                  _scroll.jumpTo(
                                    (offset + _scroll.position.maxScrollExtent - extent).clamp(
                                      0.0,
                                      _scroll.position.maxScrollExtent,
                                    ),
                                  );
                                }
                              });
                            },
                      child: Text(state.loadingOlder ? 'Đang tải…' : 'Xem tin nhắn cũ hơn'),
                    ),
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
                        : const SizedBox.shrink(),
                  if (state.conversation != null &&
                      state.messages.isEmpty &&
                      !state.loading &&
                      state.failure == null)
                    const EmptyNotice(
                      title: 'Chưa có tin nhắn',
                      message: 'Gửi lời chào để bắt đầu.',
                    ),
                  for (var index = 0; index < state.messages.length; index++) ...[
                    if (index == 0 ||
                        !_sameDay(state.messages[index - 1].sentAt, state.messages[index].sentAt))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s3),
                        child: Text(
                          _chatDate(state.messages[index].sentAt),
                          textAlign: TextAlign.center,
                          style: AppTypography.caption,
                        ),
                      ),
                    _Bubble(
                      key: ValueKey(state.messages[index].messageId),
                      message: state.messages[index],
                      mine: state.messages[index].sentBy(own),
                      onImageLoaded: () {
                        if (_followingLatest) _toLatest();
                      },
                    ),
                  ],
                  const SizedBox(height: AppSpacing.s2),
                ],
              ),
            ),
          ),
          if (state.actionFailure != null)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.s2),
              child: InlineAlert(
                tone: AlertTone.danger,
                message: networkingMessage(state.actionFailure!),
              ),
            ),
          if (_newMessages)
            TextButton.icon(
              onPressed: _toLatest,
              icon: const Icon(Icons.arrow_downward, size: 16),
              label: const Text('Tin nhắn mới'),
            ),
          if (!widget.live)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s3),
                child: Column(
                  children: [
                    Text(
                      blockedByMe
                          ? 'Bạn đã chặn doanh nghiệp này. Bỏ chặn sẽ kết thúc kết nối; tin nhắn cũ vẫn được giữ.'
                          : widget.connection.status == 'CLOSED'
                          ? 'Kết nối đã kết thúc. Gửi lời mời mới và chờ đối tác chấp nhận để nhắn tiếp.'
                          : pending
                          ? incoming
                                ? 'Bạn nhận được lời mời kết nối. Chấp nhận để tiếp tục nhắn tin.'
                                : 'Đã gửi lời mời. Bạn có thể nhắn tiếp sau khi đối tác chấp nhận.'
                          : 'Hiện không thể gửi tin nhắn cho doanh nghiệp này.',
                      textAlign: TextAlign.center,
                    ),
                    if (detail.actionFailure != null)
                      InlineAlert(
                        tone: AlertTone.danger,
                        message: networkingMessage(detail.actionFailure!),
                      ),
                    if (blockedByMe)
                      LoadingButton(
                        label: 'Bỏ chặn',
                        loading: detail.busy,
                        onPressed: () =>
                            context.read<ConnectionDetailCubit>().transition('unblock'),
                      ),
                    if (canRequest)
                      LoadingButton(
                        label: 'Gửi lại lời mời',
                        loading: detail.busy,
                        onPressed: tenant == null ? null : () => transition('request-again'),
                      ),
                    if (canRequest && tenant == null)
                      const Text('Chọn hiệp hội đang tham gia để gửi lời mời mới.'),
                    if (pending && incoming) ...[
                      LoadingButton(
                        label: 'Chấp nhận kết nối',
                        loading: detail.busy,
                        onPressed: () => transition('accept'),
                      ),
                      TextButton(
                        onPressed: detail.busy ? null : () => transition('decline'),
                        child: const Text('Bỏ qua'),
                      ),
                    ],
                    if (pending && !incoming)
                      TextButton(
                        onPressed: detail.busy ? null : () => transition('withdraw'),
                        child: const Text('Rút lời mời'),
                      ),
                  ],
                ),
              ),
            ),
          if (_attachmentError != null && widget.live)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.s2),
              child: InlineAlert(tone: AlertTone.danger, message: _attachmentError!),
            ),
          if (_files.isNotEmpty && widget.live)
            ChatDraftFiles(
              files: _files,
              busy: state.sending,
              onRemove: (file) => setState(() {
                _files.remove(file);
                _attachmentError = null;
              }),
            ),
          if (state.conversation != null && widget.live)
            DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                border: Border(
                  top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s3,
                    vertical: AppSpacing.s2,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      PopupMenuButton<String>(
                        tooltip: 'Đính kèm',
                        enabled: !state.sending && !_picking,
                        icon: _picking
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.add_circle_outline),
                        onSelected: _pick,
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'image', child: Text('Ảnh PNG/JPEG/WebP')),
                          PopupMenuItem(value: 'document', child: Text('Word hoặc PDF')),
                        ],
                      ),

                      Expanded(
                        child: Focus(
                          onKeyEvent: _onInputKey,
                          child: TextField(
                            controller: _draft,
                            focusNode: _inputFocus,
                            minLines: 1,
                            maxLines: 4,
                            textCapitalization: TextCapitalization.sentences,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) {
                              _send();
                              _inputFocus.requestFocus();
                            },
                            decoration: InputDecoration(
                              labelText: 'Tin nhắn',
                              hintText: 'Nhập tin nhắn…',
                              filled: true,
                              fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide: BorderSide.none,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s2),
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _draft,
                        builder: (context, value, _) => IconButton.filled(
                          tooltip: 'Gửi',
                          icon: state.sending
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.send_rounded),
                          onPressed: state.sending || (value.text.trim().isEmpty && _files.isEmpty)
                              ? null
                              : _send,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

bool _sameDay(DateTime? a, DateTime? b) {
  if (a == null || b == null) return a == b;
  final left = vietnamWallTime(a);
  final right = vietnamWallTime(b);
  return left.year == right.year && left.month == right.month && left.day == right.day;
}

String _chatDate(DateTime? value) {
  if (value == null) return '';
  final day = vietnamWallTime(value);
  return '${day.day} tháng ${day.month}, ${day.year}';
}

String _chatTime(DateTime? value) {
  if (value == null) return '';
  final time = vietnamWallTime(value);
  return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    super.key,
    required this.message,
    required this.mine,
    required this.onImageLoaded,
  });
  final ChatMessage message;
  final bool mine;
  final VoidCallback onImageLoaded;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = mine ? colors.onPrimary : colors.onSurface;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .8),
        margin: const EdgeInsets.only(bottom: AppSpacing.s2),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: mine ? colors.primary : colors.surfaceContainerLow,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 4),
            bottomRight: Radius.circular(mine ? 4 : 18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (message.content.isNotEmpty)
              Text(message.content, style: AppTypography.bodyMedium.copyWith(color: foreground)),
            for (final file in message.attachments)
              ChatReceivedFile(
                key: ValueKey(file.id),
                file: file,
                foreground: foreground,
                onImageLoaded: onImageLoaded,
              ),
            const SizedBox(height: 3),
            Text(
              _chatTime(message.sentAt),
              style: AppTypography.caption.copyWith(
                fontSize: 10,
                color: foreground.withValues(alpha: .75),
              ),
            ),
          ],
        ),
      ),
    );
  }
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
    final now = vietnamWallTime(DateTime.now());
    final date = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      initialDate: _start == null ? now.add(const Duration(days: 1)) : vietnamWallTime(_start!),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (time == null) return;
    setState(
      () => _start = vietnamInstant(date.year, date.month, date.day, time.hour, time.minute),
    );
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
      if (id != null) _openFromSheet(context, networkingMeetingPath(id));
    },
    builder: (context, state) {
      final invited = _invited ?? state.candidates.toSet();
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          if (state.loading) const LinearProgressIndicator(),
          Text(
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
          Text('Mời đại diện đối tác', style: AppTypography.bodySemiBold),
          if (!state.loading && state.candidates.isEmpty)
            const InlineAlert(
              tone: AlertTone.warning,
              message: 'Đối tác chưa có người đại diện đủ điều kiện. Hãy thử tải lại sau.',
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
