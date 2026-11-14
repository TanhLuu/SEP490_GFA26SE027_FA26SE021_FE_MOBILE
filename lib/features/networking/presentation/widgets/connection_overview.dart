import 'package:bizconnect_mobile/features/networking/domain/connection_context.dart';
import 'package:flutter/material.dart';
import '../../../../core/widgets/d_list.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';

import '../../domain/networking_messages.dart';

import '../bloc/networking_cubits.dart';
import '../networking_paths.dart';

import 'connection_overview_actions.dart';
import 'connection_overview_content.dart';
import '../pages/connection_pages_helpers.dart';

class ConnectionOverview extends StatefulWidget {
  const ConnectionOverview({super.key, required this.state});
  final ConnectionDetailState state;

  @override
  State<ConnectionOverview> createState() => _OverviewState();
}

class _OverviewState extends State<ConnectionOverview> {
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
    final name = connection.counterpartName(own) ?? 'Đối tác';
    // Design D: who it is and where the connection stands, the facts on one fill, how it began,
    // the answer it waits for, then every other action as a quiet row.
    return RefreshIndicator(
      onRefresh: context.read<ConnectionDetailCubit>().load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          if (state.loading || state.busy) const LinearProgressIndicator(),
          ConnectionOverviewActions(connection: connection, own: own, name: name),
          if (connection.status == 'UNAVAILABLE')
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                'Hiện không thể tiếp tục trao đổi với doanh nghiệp này.',
                style: AppTypography.bodyMedium,
              ),
            ),
          const SizedBox(height: 18),
          ConnectionOverviewContent(incoming: incoming, connection: connection, own: own),
          if (connection.requestMessage?.isNotEmpty == true) ...[
            const DHeading('Lời nhắn'),
            Text(connection.requestMessage!, style: AppTypography.bodyLarge),
          ],
          if (state.detail!.contexts.isNotEmpty) ...[
            const DHeading('Bắt đầu từ'),
            for (final (index, item) in state.detail!.contexts.indexed)
              _OverviewSection2(item: item, index: index, state: state),
          ],
          if (state.actionFailure != null) ...[
            const SizedBox(height: 12),
            InlineAlert(tone: AlertTone.danger, message: networkingMessage(state.actionFailure!)),
          ],
          if (pending && incoming) ...[
            const SizedBox(height: 20),
            _OverviewActions(state: state, run: _run),
          ],
          const DHeading('Thao tác'),
          if (pending && !incoming)
            DActionRow(
              icon: Icons.undo_rounded,
              label: 'Rút lời mời',
              onTap: state.busy ? null : () => _run('withdraw'),
            ),
          if (connection.status == 'BLOCKED' &&
              connection.blockedByCompanyId?.toLowerCase() == own.toLowerCase())
            DActionRow(
              icon: Icons.lock_open_rounded,
              label: 'Bỏ chặn',
              onTap: state.busy ? null : () => _run('unblock'),
            ),
          if (['CANCELLED', 'DECLINED', 'CLOSED'].contains(connection.status))
            _OverviewSection(state: state, run: _run),
          if (connected) _OverviewContent(state: state, run: _run),
          if (pending || connected) _OverviewDetails(state: state, run: _run),
          const SizedBox(height: 12),
          Text(
            'Nội dung tin nhắn chỉ dành cho người đại diện của hai doanh nghiệp.',
            style: AppTypography.caption,
          ),
        ],
      ),
    );
  }
}

class _OverviewSection2 extends StatelessWidget {
  const _OverviewSection2({required this.item, required this.index, required this.state});

  final ConnectionContext item;
  final int index;
  final ConnectionDetailState state;

  @override
  Widget build(BuildContext context) {
    final item = this.item;
    final index = this.index;
    final state = this.state;
    return DListRow(
      title: switch (item.sourceType) {
        'DIRECT' => 'Kết nối trực tiếp',
        'BUSINESS_NEED' => 'Từ bài đăng B2B',
        'BUSINESS_CARD' => 'Từ danh thiếp',
        'INTRODUCTION' => 'Từ lời giới thiệu',
        'AI_RECOMMENDATION' => 'Từ gợi ý AI',
        _ => item.sourceType,
      },
      subtitle: when(item.createdAt),
      last: index == state.detail!.contexts.length - 1,
      onTap: item.sourceType == 'BUSINESS_NEED' && item.sourceRefId != null
          ? () => connectionOpenFromSheet(context, networkingNeedPath(item.sourceRefId!))
          : null,
    );
  }
}

class _OverviewSection extends StatelessWidget {
  const _OverviewSection({required this.state, required this.run});

  final ConnectionDetailState state;

  final Future<void> Function(String, {String? confirmMessage, String? confirmTitle}) run;

  @override
  Widget build(BuildContext context) {
    final state = this.state;
    final run = this.run;
    return DActionRow(
      icon: Icons.send_rounded,
      label: 'Gửi lại lời mời',
      onTap: state.busy
          ? null
          : () => run(
              'request-again',
              confirmTitle: 'Gửi lại lời mời?',
              confirmMessage:
                  'Cần còn quyền giao thương tại hiệp hội đang chọn và đáp ứng thời gian chờ chống làm phiền.',
            ),
    );
  }
}

class _OverviewDetails extends StatelessWidget {
  const _OverviewDetails({required this.state, required this.run});

  final ConnectionDetailState state;

  final Future<void> Function(String, {String? confirmMessage, String? confirmTitle}) run;

  @override
  Widget build(BuildContext context) {
    final state = this.state;
    final run = this.run;
    return DActionRow(
      icon: Icons.block_rounded,
      label: 'Chặn doanh nghiệp',
      danger: true,
      onTap: state.busy
          ? null
          : () => run(
              'block',
              confirmTitle: 'Chặn doanh nghiệp này?',
              confirmMessage:
                  'Hai bên không thể gửi tin nhắn. Cuộc trò chuyện vẫn được giữ. Khi bỏ chặn, kết nối sẽ kết thúc; muốn nhắn lại cần gửi và chấp nhận lời mời mới.',
            ),
    );
  }
}

class _OverviewContent extends StatelessWidget {
  const _OverviewContent({required this.state, required this.run});

  final ConnectionDetailState state;

  final Future<void> Function(String, {String? confirmMessage, String? confirmTitle}) run;

  @override
  Widget build(BuildContext context) {
    final state = this.state;
    final run = this.run;
    return DActionRow(
      icon: Icons.link_off_rounded,
      label: 'Kết thúc kết nối',
      danger: true,
      onTap: state.busy
          ? null
          : () => run(
              'close',
              confirmTitle: 'Kết thúc kết nối?',
              confirmMessage: 'Cuộc trò chuyện riêng sẽ đóng; hai bên không thể nhắn tin tiếp.',
            ),
    );
  }
}

class _OverviewActions extends StatelessWidget {
  const _OverviewActions({required this.state, required this.run});

  final ConnectionDetailState state;

  final Future<void> Function(String, {String? confirmMessage, String? confirmTitle}) run;

  @override
  Widget build(BuildContext context) {
    final state = this.state;
    final run = this.run;
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: state.busy ? null : () => run('decline'),
            child: const Text('Từ chối'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: LoadingButton(
            label: 'Chấp nhận',
            loading: state.busy,
            onPressed: () => run('accept'),
          ),
        ),
      ],
    );
  }
}
