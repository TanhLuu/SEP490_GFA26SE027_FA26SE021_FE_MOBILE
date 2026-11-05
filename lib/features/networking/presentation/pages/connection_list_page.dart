import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/feature_showcase.dart';
import '../../../community/presentation/bloc/community_cubits.dart';
import '../../../community/presentation/widgets/community_widgets.dart';
import '../../data/networking_repository.dart';
import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';
import '../bloc/connection_workspace_cubit.dart';
import '../networking_paths.dart';
import 'company_name.dart';
import '../../../../app/router/business_shell.dart';

class ConnectionListPage extends StatelessWidget {
  const ConnectionListPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        ConnectionWorkspaceCubit(context.read<NetworkingRepository>(), ownCompanyId(context))
          ..refresh(),
    child: const _ConnectionWorkspace(),
  );
}

class _ConnectionWorkspace extends StatefulWidget {
  const _ConnectionWorkspace();
  @override
  State<_ConnectionWorkspace> createState() => _ConnectionWorkspaceState();
}

class _ConnectionWorkspaceState extends State<_ConnectionWorkspace> {
  final search = TextEditingController();
  int tab = 0;
  String? tenantId;
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> open(String path) async {
    await context.push(path);
    if (mounted) await context.read<ConnectionWorkspaceCubit>().refresh();
  }

  void filter() => context.read<ConnectionWorkspaceCubit>().search(search.text, tenantId);

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<ConnectionWorkspaceCubit, ConnectionWorkspaceState>(
    builder: (context, state) {
      final cubit = context.read<ConnectionWorkspaceCubit>();
      final scope = context.watch<CommunityScopeCubit>().state;
      final current = scope.current;
      return Scaffold(
        appBar: businessAppBar(
          context,
          AppBar(
            title: const Text('Kết nối'),
            actions: [
              IconButton(
                tooltip: 'Tìm doanh nghiệp',
                icon: const Icon(Icons.person_add_alt_1),
                onPressed: current == null ? null : () => open(networkingCompaniesPath),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(AppSpacing.minTouchTarget),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [
                    const ButtonSegment(value: 0, label: Text('Tin nhắn')),
                    const ButtonSegment(value: 1, label: Text('Danh bạ')),
                    ButtonSegment(
                      value: 2,
                      label: Text(
                        'Lời mời${state.list(ConnectionSection.received).total > 0 ? ' · ${state.list(ConnectionSection.received).total}' : ''}',
                      ),
                    ),
                  ],
                  selected: {tab},
                  onSelectionChanged: (values) => setState(() => tab = values.single),
                ),
              ),
            ),
          ),
        ),
        body: RefreshIndicator(
          onRefresh: () => cubit.refresh(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
              const FeatureShowcase(
                eyebrow: 'Quan hệ doanh nghiệp',
                title: 'Từ lời chào đến hợp tác.',
                description: 'Tiếp tục cuộc trò chuyện, kết nối đối tác và mở ra những cơ hội mới.',
                icon: Icons.handshake_outlined,
              ),
              if (state.failure != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.s3),
                  child: InlineAlert(
                    tone: AlertTone.danger,
                    message: networkingMessage(state.failure!),
                  ),
                ),
              if (tab != 0) ...[
                FilledButton.icon(
                  onPressed: current == null ? null : () => open(networkingCompaniesPath),
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const Text('Tìm doanh nghiệp'),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.s3),
                  child: Text(
                    current == null
                        ? 'Tham gia hiệp hội để tìm đối tác mới. Danh bạ đã kết nối vẫn được giữ.'
                        : 'Tìm đối tác mới trong ${current.name}.',
                    style: AppTypography.caption,
                  ),
                ),
              ],
              if (tab < 2) ...[
                TextField(
                  controller: search,
                  maxLength: 200,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => filter(),
                  decoration: InputDecoration(
                    labelText: 'Tìm đối tác',
                    hintText: 'Tên hoặc ngành nghề',
                    counterText: '',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      tooltip: 'Tìm đối tác',
                      onPressed: filter,
                      icon: const Icon(Icons.arrow_forward),
                    ),
                  ),
                ),
                if (scope.associations.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.s3),
                    child: DropdownButtonFormField<String>(
                      itemHeight: null,
                      isDense: MediaQuery.textScalerOf(context).scale(14) <= 18,
                      initialValue: tenantId ?? '',
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Hiệp hội'),
                      items: [
                        const DropdownMenuItem(value: '', child: Text('Tất cả hiệp hội')),
                        ...scope.associations.map(
                          (a) => DropdownMenuItem(
                            value: a.tenantId,
                            child: Text(a.name, overflow: TextOverflow.ellipsis),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() => tenantId = value == '' ? null : value);
                        filter();
                      },
                    ),
                  ),
                const SizedBox(height: AppSpacing.s3),
                Text(
                  tab == 0
                      ? 'Các cuộc trò chuyện được giữ lại, kể cả khi chưa thể gửi tin nhắn.'
                      : 'Đối tác đã chấp nhận kết nối ở các hiệp hội của bạn.',
                  style: AppTypography.caption,
                ),
                _section(state, tab == 0 ? ConnectionSection.messages : ConnectionSection.contacts),
              ] else ...[
                Text('Cần bạn phản hồi', style: AppTypography.titleSmall),
                _section(state, ConnectionSection.received),
                const SizedBox(height: AppSpacing.s6),
                Text('Bạn đã gửi', style: AppTypography.titleSmall),
                _section(state, ConnectionSection.sent),
              ],
            ],
          ),
        ),
      );
    },
  );

  Widget _section(ConnectionWorkspaceState state, ConnectionSection section) {
    final list = state.list(section);
    final cubit = context.read<ConnectionWorkspaceCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (list.loading)
          const Padding(padding: EdgeInsets.all(AppSpacing.s3), child: LinearProgressIndicator()),
        if (list.failure != null)
          FailureNotice(
            failure: list.failure!,
            message: networkingMessage(list.failure!),
            onRetry: () => cubit.load(section),
          ),
        if (list.isEmpty)
          EmptyNotice(
            title: switch (section) {
              ConnectionSection.contacts => 'Chưa có đối tác trong danh bạ',
              ConnectionSection.received => 'Không có lời mời cần phản hồi',
              ConnectionSection.sent => 'Chưa có lời mời đang gửi',
              ConnectionSection.messages => 'Chưa có cuộc trò chuyện',
            },
            message: section == ConnectionSection.contacts
                ? 'Bấm Tìm doanh nghiệp để gửi lời mời. Đối tác sẽ xuất hiện ở đây khi chấp nhận.'
                : 'Kéo xuống để cập nhật danh sách.',
          ),
        for (final connection in list.items)
          _card(connection, state.busy.contains(connection.connectionId), section),
        if (list.hasMore)
          TextButton(
            onPressed: list.loading ? null : () => cubit.load(section, more: true),
            child: const Text('Xem thêm'),
          ),
      ],
    );
  }

  Widget _card(Connection connection, bool busy, ConnectionSection section) {
    final scope = context.read<CommunityScopeCubit>().state;
    final own = ownCompanyId(context);
    final canInteract = scope.associations.any(
      (a) => a.membershipStatus == 'ACTIVE' && connection.tenantIds.contains(a.tenantId),
    );
    final currentTenant = scope.current?.tenantId ?? '';
    final tenantNames = scope.associations
        .where((a) => connection.tenantIds.contains(a.tenantId))
        .map((a) => a.name)
        .toList();
    void detail([String? tab]) => open(
      '${networkingConnectionPath(connection.connectionId)}${tab == null ? '' : '?tab=$tab'}',
    );
    if (section == ConnectionSection.messages) {
      return Card(
        child: ListTile(
          contentPadding: const EdgeInsets.all(AppSpacing.s3),
          leading: const CircleAvatar(child: Icon(Icons.business_outlined)),
          title: Text(
            connection.counterpartName(own) ?? 'Doanh nghiệp',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.titleSmall,
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  connection.status == 'BLOCKED'
                      ? 'Bạn đã chặn doanh nghiệp này.'
                      : connection.status != 'CONNECTED'
                      ? 'Hiện không thể gửi tin nhắn.'
                      : 'Mở cuộc trò chuyện',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (connection.lastMessageAt != null)
                  Text(when(connection.lastMessageAt), style: AppTypography.caption),
              ],
            ),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => detail('messages'),
        ),
      );
    }
    Future<void> action(String command) async {
      final ok = await context.read<ConnectionWorkspaceCubit>().transition(connection, command);
      if (!mounted || !ok) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            command == 'accept'
                ? 'Đã thêm đối tác vào danh bạ.'
                : command == 'withdraw'
                ? 'Đã rút lời mời.'
                : 'Đã cập nhật kết nối.',
          ),
          action: command == 'accept'
              ? SnackBarAction(label: 'Nhắn tin ngay', onPressed: () => detail('messages'))
              : null,
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleAvatar(child: Icon(Icons.business_outlined)),
                const SizedBox(width: AppSpacing.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CompanyName(
                        tenantId: currentTenant,
                        companyId: connection.counterpartOf(own),
                        name: connection.counterpartName(own),
                        style: AppTypography.titleSmall,
                      ),
                      if (connection.partnerIndustries.isNotEmpty)
                        Text(
                          connection.partnerIndustries.join(' · '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      if (tenantNames.isNotEmpty)
                        Text(tenantNames.join(' · '), style: AppTypography.caption),
                      if (section != ConnectionSection.contacts)
                        Text(
                          '${connectionStatusLabels[connection.status] ?? connection.status} · ${when(connection.requestedAt)}',
                          style: AppTypography.caption,
                        ),
                    ],
                  ),
                ),
                if (section == ConnectionSection.contacts && canInteract)
                  PopupMenuButton<String>(
                    clipBehavior: Clip.antiAlias,
                    tooltip: 'Thao tác với đối tác',
                    onSelected: (value) async {
                      if (value == 'info') {
                        detail();
                        return;
                      }
                      if (value == 'meetings') {
                        detail('meetings');
                        return;
                      }
                      final confirmed = await showConfirmSheet(
                        context,
                        title: value == 'close' ? 'Kết thúc kết nối?' : 'Chặn doanh nghiệp này?',
                        message: 'Hai bên sẽ không thể tiếp tục nhắn tin.',
                        confirmLabel: value == 'close' ? 'Kết thúc kết nối' : 'Chặn',
                      );
                      if (confirmed && mounted) await action(value);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'info', child: Text('Xem thông tin')),
                      PopupMenuItem(value: 'meetings', child: Text('Đặt lịch hẹn')),
                      PopupMenuItem(value: 'close', child: Text('Kết thúc kết nối')),
                      PopupMenuItem(value: 'block', child: Text('Chặn doanh nghiệp')),
                    ],
                  ),
              ],
            ),
            if (connection.requestMessage?.isNotEmpty == true &&
                section != ConnectionSection.contacts)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.s3),
                child: Text(connection.requestMessage!),
              ),
            const SizedBox(height: AppSpacing.s3),
            if (!canInteract && section != ConnectionSection.messages)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s2),
                child: Text(
                  'Hiện chỉ xem thông tin. Cần tư cách hội viên đang hoạt động để tiếp tục giao thương.',
                  style: AppTypography.caption,
                ),
              ),
            if (busy) const LinearProgressIndicator(),
            if (section == ConnectionSection.contacts)
              FilledButton.icon(
                onPressed: busy ? null : () => detail(canInteract ? 'messages' : null),
                icon: Icon(canInteract ? Icons.chat_bubble_outline : Icons.info_outline),
                label: Text(canInteract ? 'Nhắn tin' : 'Xem thông tin'),
              ),
            if (section == ConnectionSection.received && canInteract)
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: busy ? null : () => action('accept'),
                      child: const Text('Chấp nhận'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s2),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: busy ? null : () => action('decline'),
                      child: const Text('Bỏ qua'),
                    ),
                  ),
                ],
              ),
            if (section == ConnectionSection.sent)
              OutlinedButton(
                onPressed: busy || !canInteract ? null : () => action('withdraw'),
                child: const Text('Rút lời mời'),
              ),
            if (section != ConnectionSection.contacts)
              TextButton(onPressed: () => detail(), child: const Text('Xem thông tin')),
          ],
        ),
      ),
    );
  }
}
