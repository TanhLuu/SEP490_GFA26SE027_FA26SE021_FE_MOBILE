import '../../../../core/utils/date_format.dart';
import '../widgets/meeting_overlap.dart';
import '../../../../core/bloc/paged_bloc.dart';
import 'package:flutter/material.dart';
import 'package:bizconnect_mobile/features/company/company_api.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/d_list.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../../community/domain/community_models.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';
import '../bloc/networking_blocs.dart';
import '../widgets/meeting_history.dart';
import '../widgets/meeting_reschedule.dart';
import '../networking_paths.dart';
import '../networking_identity.dart';
import '../../../../app/router/business_shell.dart';
part 'meeting_detail_view.dart';
part 'meeting_header.dart';
part 'meeting_answer_bar.dart';
part 'meeting_participant_row.dart';
part 'meeting_facts.dart';

class MeetingListPage extends StatefulWidget {
  const MeetingListPage({super.key});
  @override
  State<MeetingListPage> createState() => _MeetingListPageState();
}

class _MeetingListPageState extends State<MeetingListPage> {
  String _view = 'upcoming';
  int _generation = 0;

  /// Meetings to answer, on top of the upcoming ones.
  List<Meeting> _waiting = const [];
  int _waitingTotal = 0;
  late final AppLifecycleListener _lifecycle;
  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (mounted) setState(() => _generation++);
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final own = ownCompanyId(context);
    final repository = context.read<NetworkingRepository>();
    return BlocProvider(
      key: ValueKey((_view, _generation)),
      create: (_) => PagedBloc<Meeting>((page) async {
        // Both parts of the page come from one load, so an answered meeting never shows twice.
        if (page == 1 && _view == 'upcoming') {
          // Without its answer the same meetings still show in the list below.
          final pending = repository
              .meetings(own, 1, view: 'pending')
              .then<CommunityPage<Meeting>?>((value) => value, onError: (_) => null);
          final list = await repository.meetings(own, page, view: _view);
          final waiting = await pending;
          _waiting = waiting?.items ?? const [];
          _waitingTotal = waiting?.totalCount ?? 0;
          return list;
        }
        return repository.meetings(own, page, view: _view);
      })..add(PageRefreshRequested()),
      child: Scaffold(
        appBar: businessAppBar(context, AppBar(title: const Text('Lịch hẹn giao thương'))),
        body: PagedListView<Meeting>(
          copy: networkingCopy,
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ParticipationViewFilter(
                label: 'Trạng thái',
                value: _view,
                options: const {
                  'upcoming': 'Sắp tới và đang diễn ra',
                  'pending': 'Chờ bạn xác nhận',
                  'history': 'Lịch sử',
                },
                onChanged: (value) => setState(() => _view = value),
              ),
              if (_view == 'upcoming')
                BlocBuilder<PagedBloc<Meeting>, PagedState<Meeting>>(
                  builder: (context, state) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_waiting.isNotEmpty) ...[
                        DHeading('Chờ bạn xác nhận ($_waitingTotal)', top: 4),
                        for (final meeting in _waiting) _row(meeting),
                        if (_waitingTotal > _waiting.length)
                          TextButton(
                            onPressed: () => setState(() => _view = 'pending'),
                            child: const Text('Xem tất cả lịch chờ xác nhận'),
                          ),
                        if (state.items.any((meeting) => !_onTop(meeting)))
                          const DHeading('Lịch hẹn khác'),
                      ],
                    ],
                  ),
                ),
            ],
          ),
          describe: networkingMessage,
          emptyTitle: switch (_view) {
            'pending' => 'Không có lịch nào chờ bạn xác nhận',
            'history' => 'Chưa có lịch hẹn đã qua',
            _ => 'Chưa có lịch hẹn sắp tới',
          },
          emptyMessage: 'Đề xuất lịch hẹn từ trang kết nối với doanh nghiệp đối tác.',
          itemBuilder: (context, meeting) =>
              _view == 'upcoming' && _onTop(meeting) ? const SizedBox.shrink() : _row(meeting),
        ),
      ),
    );
  }

  bool _onTop(Meeting meeting) => _waiting.any((item) => item.meetingId == meeting.meetingId);

  Widget _row(Meeting meeting) => DListRow(
    leading: DDateBadge(_calendarDay(meeting.startsAt)),
    title: meeting.title,
    lead: meeting.labelAt(DateTime.now(), meetingStatusLabels[meeting.status] ?? meeting.status),
    leadColor: dStatusColor(meeting.status),
    subtitle: [
      meeting.partnerName,
      _time(meeting.startsAt),
      meeting.meetingType == 'ONLINE' ? 'Trực tuyến' : meeting.locationText ?? 'Gặp trực tiếp',
    ].whereType<String>().join(' · '),
    onTap: () async {
      await context.push(networkingMeetingPath(meeting.meetingId));
      if (mounted) setState(() => _generation++);
    },
  );
}

class MeetingDetailPage extends StatelessWidget {
  const MeetingDetailPage({super.key, required this.meetingId});
  final String meetingId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        MeetingBloc(context.read<NetworkingRepository>(), ownCompanyId(context), meetingId)
          ..add(MeetingLoadRequested()),
    child: BlocBuilder<MeetingBloc, MeetingState>(
      builder: (context, state) {
        final bloc = context.read<MeetingBloc>();
        final meeting = state.meeting;
        final own = ownCompanyId(context).toLowerCase();
        final account = ownAccountId(context);
        final mine = meeting?.participantFor(account);
        final answer =
            meeting != null &&
            meeting.active &&
            meeting.startsAt?.isAfter(DateTime.now()) == true &&
            mine?.responseStatus == 'PENDING';
        String who(MeetingParticipant participant) => participant.companyId.toLowerCase() == own
            ? (participant == mine
                  ? 'Bạn'
                  : 'Doanh nghiệp của bạn · ${participant.accountName ?? 'Người đại diện chưa có tên'}')
            : '${participant.companyName ?? 'Đối tác'} · ${participant.accountName ?? 'Người đại diện chưa có tên'}';
        return _MeetingDetailView(
          answer: answer,
          bloc: bloc,
          meeting: meeting,
          mine: mine,
          onComplete: state.busy ? null : () => bloc.add(const MeetingCompleteRequested()),
          onCancel: state.busy
              ? null
              : () async {
                  final confirmed = await showConfirmSheet(
                    context,
                    title: answer ? 'Từ chối lịch hẹn?' : 'Hủy lịch hẹn?',
                    message: 'Lịch hẹn đã hủy không thể khôi phục.',
                    confirmLabel: answer ? 'Từ chối' : 'Hủy lịch hẹn',
                  );
                  if (confirmed &&
                      !bloc.isClosed &&
                      bloc.state.meeting?.version == meeting?.version) {
                    await bloc.ask(MeetingCancelRequested());
                  }
                },
          state: state,
          who: who,
        );
      },
    ),
  );
}

DateTime? _calendarDay(DateTime? instant) {
  if (instant == null) return null;
  final day = vietnamWallTime(instant);
  return DateTime(day.year, day.month, day.day);
}

String? _time(DateTime? at) {
  final local = at == null ? null : vietnamWallTime(at);
  if (local == null) return null;
  return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}
