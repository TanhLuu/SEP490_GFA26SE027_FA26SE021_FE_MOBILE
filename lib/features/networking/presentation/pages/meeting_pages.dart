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
  String _status = '';

  @override
  Widget build(BuildContext context) {
    final own = ownCompanyId(context);
    return BlocProvider(
      key: ValueKey(_status),
      create: (_) => PagedBloc<Meeting>(
        (page) => context.read<NetworkingRepository>().meetings(
          own,
          page,
          status: _status.isEmpty ? null : _status,
        ),
      )..add(PageRefreshRequested()),
      child: Scaffold(
        appBar: businessAppBar(context, AppBar(title: const Text('Lịch hẹn giao thương'))),
        body: PagedListView<Meeting>(
          copy: networkingCopy,
          header: ParticipationViewFilter(
            label: 'Trạng thái',
            value: _status,
            options: const {'': 'Tất cả', ...meetingStatusLabels},
            onChanged: (value) => setState(() => _status = value),
          ),
          describe: networkingMessage,
          emptyTitle: 'Chưa có lịch hẹn',
          emptyMessage: 'Đề xuất lịch hẹn từ trang kết nối với doanh nghiệp đối tác.',
          itemBuilder: (context, meeting) => DListRow(
            leading: DDateBadge(meeting.startsAt),
            title: meeting.title,
            lead: meetingStatusLabels[meeting.status] ?? meeting.status,
            leadColor: dStatusColor(meeting.status),
            subtitle: [
              _time(meeting.startsAt),
              meeting.meetingType == 'ONLINE'
                  ? 'Trực tuyến'
                  : meeting.locationText ?? 'Gặp trực tiếp',
            ].whereType<String>().join(' · '),
            onTap: () => context.push(networkingMeetingPath(meeting.meetingId)),
          ),
        ),
      ),
    );
  }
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
                    title: 'Hủy lịch hẹn?',
                    message: 'Lịch hẹn đã hủy không thể khôi phục.',
                    confirmLabel: 'Hủy lịch hẹn',
                  );
                  if (confirmed) await bloc.ask(MeetingCancelRequested());
                },
          state: state,
          who: who,
        );
      },
    ),
  );
}

String? _time(DateTime? at) {
  final local = at?.toLocal();
  if (local == null) return null;
  return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}
