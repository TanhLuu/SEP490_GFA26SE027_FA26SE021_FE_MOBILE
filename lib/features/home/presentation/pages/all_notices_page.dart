import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';

import '../../../../app/router/business_shell.dart' show businessAppBar;
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../../community/domain/community_repository.dart';
import '../bloc/all_notices_bloc.dart';
import '../widgets/business_home_group.dart';
import '../widgets/today_line_style.dart';
import '../widgets/today_notices.dart';

/// "Thông báo từ hiệp hội": every notice the company's associations sent, newest first, each
/// tagged with its association; filtered by association or to the unread ones, and read further
/// back page by page.
class AllNoticesPage extends StatefulWidget {
  const AllNoticesPage({super.key});

  @override
  State<AllNoticesPage> createState() => _AllNoticesPageState();
}

class _AllNoticesPageState extends State<AllNoticesPage> {
  List<({String tenantId, String name})>? _associations;

  /// Why the associations could not be read; without them there is no notice to ask for.
  AppFailure? _failure;

  @override
  void initState() {
    super.initState();
    _loadAssociations();
  }

  /// The active associations; the list is loaded by the first screen that needs it.
  Future<void> _loadAssociations() async {
    final scope = context.read<CommunityScopeBloc>();
    if (scope.state.associations.isEmpty) await scope.ask(CommunityScopeLoadRequested());
    if (!mounted) return;
    final associations = scope.state.associations;
    setState(() {
      _failure = associations.isEmpty ? scope.state.failure : null;
      _associations = _failure != null
          ? null
          : [
              for (final a in associations)
                if (a.membershipStatus == 'ACTIVE') (tenantId: a.tenantId, name: a.name),
            ];
    });
  }

  void _retry() {
    setState(() => _failure = null);
    _loadAssociations();
  }

  @override
  Widget build(BuildContext context) {
    final associations = _associations;
    return Scaffold(
      appBar: businessAppBar(context, AppBar(title: const Text('Thông báo từ hiệp hội'))),
      body: _failure != null
          ? ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, AppSpacing.s8),
              children: [
                RecordError(
                  failure: _failure!,
                  reload: _retry,
                  message: 'Không tải được thông báo. Vui lòng thử lại.',
                ),
              ],
            )
          : associations == null
          ? const Center(child: CircularProgressIndicator())
          : BlocProvider(
              create: (_) =>
                  AllNoticesBloc(context.read<CommunityRepository>(), associations)
                    ..add(AllNoticesLoadRequested()),
              child: _NoticeList(associations: associations),
            ),
    );
  }
}

class _NoticeList extends StatelessWidget {
  const _NoticeList({required this.associations});
  final List<({String tenantId, String name})> associations;

  @override
  Widget build(BuildContext context) => BlocBuilder<AllNoticesBloc, AllNoticesState>(
    builder: (context, state) {
      final bloc = context.read<AllNoticesBloc>();
      final visible = state.visible;
      return RefreshIndicator(
        onRefresh: () => bloc.ask(AllNoticesLoadRequested()),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, AppSpacing.s8),
          children: [
            FilterPillRow(
              children: [
                if (associations.length > 1)
                  ParticipationViewFilter(
                    label: 'Hiệp hội',
                    value: state.tenantId ?? '',
                    standalone: false,
                    options: {
                      '': 'Tất cả hiệp hội',
                      for (final a in associations) a.tenantId: a.name,
                    },
                    onChanged: (value) =>
                        bloc.add(AllNoticesFilterChanged(value.isEmpty ? null : value)),
                  ),
                FilterPill(
                  label: 'Chưa đọc',
                  active: state.unreadOnly,
                  onTap: () => bloc.add(const AllNoticesUnreadToggled()),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (state.failure != null)
              RecordError(
                failure: state.failure!,
                reload: () => bloc.add(AllNoticesLoadRequested()),
                message: 'Không tải được thông báo. Vui lòng thử lại.',
              ),
            if (state.loading && state.notices.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (visible.isEmpty && state.failure == null)
              EmptyBlock(
                icon: Icons.mark_email_read_outlined,
                title: state.unreadOnly ? 'Không có thông báo chưa đọc' : 'Chưa có thông báo nào',
                message: 'Thông báo hiệp hội gửi cho doanh nghiệp sẽ hiện ở đây.',
              )
            else if (visible.isNotEmpty)
              BusinessHomeGroup(
                children: [
                  for (final notice in visible)
                    TodayNoticeRow(
                      notice: notice,
                      onTap: () async {
                        await openInAssociation(
                          context,
                          notice.tenantId,
                          communityNoticePath(notice.noticeId),
                        );
                        bloc.add(AllNoticesNoticeRead(notice.noticeId));
                      },
                    ),
                ],
              ),
            if (state.hasMore && state.notices.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: OutlinedButton(
                  onPressed: state.loading ? null : () => bloc.add(AllNoticesMoreRequested()),
                  child: Text(state.loading ? 'Đang tải…' : 'Xem thông báo cũ hơn'),
                ),
              ),
          ],
        ),
      );
    },
  );
}
