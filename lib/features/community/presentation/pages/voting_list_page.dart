import '../../../../core/bloc/paged_bloc.dart';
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
  const VotingListPage({super.key});
  @override
  State<VotingListPage> createState() => _VotingListPageState();
}

class _VotingListPageState extends State<VotingListPage> {
  String _view = 'pending';

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Biểu quyết',
    child: (context, association) => BlocProvider(
      key: ValueKey('${association.tenantId}:$_view'),
      create: (_) => PagedBloc<VotingSummary>(
        (page) => context.read<CommunityRepository>().votingSessions(
          association.tenantId,
          page,
          view: _view,
        ),
      )..add(PageRefreshRequested()),
      child: Scaffold(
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
                  'pending': 'Cần bỏ phiếu',
                  'voted': 'Đã tham gia',
                  'closed': 'Đã kết thúc',
                },
                onChanged: (value) => setState(() => _view = value),
              ),
            ],
          ),
          emptyTitle: 'Chưa có phiên biểu quyết',
          emptyMessage:
              'Danh sách gồm phiên đang mở và lịch sử mà doanh nghiệp đủ điều kiện tham gia.',
          forbiddenView: const EmptyNotice(
            title: 'Biểu quyết chưa khả dụng',
            message:
                'Hiệp hội chưa bật tính năng biểu quyết, hoặc doanh nghiệp chưa có tư cách hội viên phù hợp.',
          ),
          itemBuilder: (context, session) => Card(
            child: ListTile(
              title: Text(
                session.title,
                style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '${session.status == 'OPEN'
                    ? 'Đang mở'
                    : session.status == 'CLOSED'
                    ? 'Đã đóng'
                    : 'Đã hủy'} · Đóng ${when(session.closesAt)}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(communityBallotPath(session.votingSessionId)),
            ),
          ),
        ),
      ),
    ),
  );
}
