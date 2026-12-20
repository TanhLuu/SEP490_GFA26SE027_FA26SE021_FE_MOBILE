import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/community_repository.dart';
import '../../domain/community_messages.dart';
import '../../domain/community_models.dart';
import '../community_routes.dart';
import '../widgets/community_widgets.dart';

import '../../../../app/router/business_shell.dart';

class VotingListPage extends StatefulWidget {
  const VotingListPage({super.key, this.clock});
  final DateTime Function()? clock;
  @override
  State<VotingListPage> createState() => _VotingListPageState();
}

class _VotingListPageState extends State<VotingListPage> {
  String _view = 'pending';

  String _summary(VotingSummary session) {
    final phase = session.phaseAt((widget.clock ?? DateTime.now)());
    if (phase == VotingPhase.cancelled) return 'Đã hủy';
    final label = switch (phase) {
      VotingPhase.open => 'Đang mở',
      VotingPhase.scheduled => 'Chưa mở',
      VotingPhase.ended => 'Đã kết thúc',
      _ => 'Chưa khả dụng',
    };
    final standing = [
      label,
      if (session.hasVoted != null) session.hasVoted! ? 'Đã bỏ phiếu' : 'Chưa bỏ phiếu',
    ].join(' · ');
    return '$standing\n${votingClosingTime(session.closesAt, session.closedAt)}';
  }

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Biểu quyết',
    child: (context, association) => ParticipationPages<VotingSummary>(
      view: _view,
      clock: widget.clock,
      expiresAt: (session) => session.status == 'OPEN' ? session.closesAt : null,
      refreshOnExpiry: const {'pending', 'closed'},
      refreshEmptyViews: const {'pending'},
      fetch: (view, page) => context.read<CommunityRepository>().votingSessions(
        association.tenantId,
        page,
        view: view,
      ),
      builder: (context, invalidate) => Scaffold(
        appBar: businessAppBar(context, AppBar(title: const Text('Biểu quyết'))),
        body: PagedListView<VotingSummary>(
          copy: votingCopy,
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ParticipationViewFilter(
                label: 'Lọc biểu quyết',
                value: _view,
                options: const {
                  'pending': 'Chờ bỏ phiếu',
                  'voted': 'Đã bỏ phiếu',
                  'closed': 'Đã kết thúc',
                },
                onChanged: (value) => setState(() => _view = value),
              ),
            ],
          ),
          emptyTitle: switch (_view) {
            'voted' => 'Doanh nghiệp chưa bỏ phiếu phiên nào',
            'closed' => 'Chưa có phiên biểu quyết đã kết thúc',
            _ => 'Không có phiên nào chờ bỏ phiếu',
          },
          emptyMessage: switch (_view) {
            'voted' => 'Các phiên doanh nghiệp đã bỏ phiếu sẽ hiện ở đây.',
            'closed' => 'Các phiên đã đóng, đã hủy hoặc đã hết giờ nhận phiếu sẽ hiện ở đây.',
            _ =>
              'Phiên chỉ hiện ở đây khi đã đến giờ bắt đầu và hiệp hội đã chốt danh sách cử tri '
                  '(các doanh nghiệp có hội viên còn hiệu lực lúc đó). Kéo xuống để làm mới.',
          },
          forbiddenView: (failure) => EmptyNotice(
            title: 'Biểu quyết chưa khả dụng',
            message: communityMessage(failure, votingCopy),
          ),
          itemBuilder: (context, session) => Card(
            child: ListTile(
              title: Text(
                session.title,
                style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(_summary(session)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await context.push(communityBallotPath(session.votingSessionId));
                if (context.mounted) invalidate();
              },
            ),
          ),
        ),
      ),
    ),
  );
}
