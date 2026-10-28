import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../community/presentation/bloc/community_cubits.dart';
import '../../../community/presentation/widgets/community_widgets.dart';
import '../../data/networking_repository.dart';
import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';
import '../bloc/networking_cubits.dart';
import '../widgets/meeting_extras.dart';
import '../networking_paths.dart';
import '../../../../app/router/business_shell.dart';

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
      create: (_) => PagedCubit<Meeting>(
        (page) => context.read<NetworkingRepository>().meetings(
          own,
          page,
          status: _status.isEmpty ? null : _status,
        ),
      )..refresh(),
      child: Scaffold(
        appBar: businessAppBar(context, AppBar(title: const Text('Lịch hẹn giao thương'))),
        body: PagedListView<Meeting>(
          copy: networkingCopy,
          header: ParticipationViewFilter(
            label: 'Trạng thái',
            value: _status,
            options: const {'': 'Tất cả trạng thái', ...meetingStatusLabels},
            onChanged: (value) => setState(() => _status = value),
          ),
          describe: networkingMessage,
          emptyTitle: 'Chưa có lịch hẹn',
          emptyMessage: 'Đề xuất lịch hẹn từ trang kết nối với doanh nghiệp đối tác.',
          itemBuilder: (context, meeting) => Card(
            child: ListTile(
              title: Text(meeting.title),
              subtitle: Text(
                '${meetingStatusLabels[meeting.status] ?? meeting.status} · ${when(meeting.startsAt)}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(networkingMeetingPath(meeting.meetingId)),
            ),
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
        MeetingCubit(context.read<NetworkingRepository>(), ownCompanyId(context), meetingId)
          ..load(),
    child: BlocBuilder<MeetingCubit, MeetingState>(
      builder: (context, state) {
        final cubit = context.read<MeetingCubit>();
        final meeting = state.meeting;
        final own = ownCompanyId(context).toLowerCase();
        final account = ownAccountId(context);
        final mine = meeting?.participantFor(account);
        return Scaffold(
          appBar: AppBar(title: const Text('Chi tiết lịch hẹn')),
          body: RefreshIndicator(
            onRefresh: cubit.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.screen),
              children: [
                if (state.loading || state.busy) const LinearProgressIndicator(),
                if (state.failure != null)
                  FailureNotice(
                    failure: state.failure!,
                    message: networkingMessage(state.failure!, networkingCopy),
                    onRetry: cubit.load,
                  ),
                if (meeting != null) ...[
                  Text(meeting.title, style: AppTypography.titleLarge),
                  const SizedBox(height: AppSpacing.s3),
                  StatusChip(meetingStatusLabels[meeting.status] ?? meeting.status),
                  Text('${when(meeting.startsAt)} – ${when(meeting.endsAt)}'),
                  if (meeting.meetingType == 'ONLINE' && meeting.meetingUrl != null)
                    TextButton.icon(
                      icon: const Icon(Icons.videocam_outlined),
                      label: const Text('Mở đường dẫn họp'),
                      onPressed: () => launchUrl(
                        Uri.parse(meeting.meetingUrl!),
                        mode: LaunchMode.externalApplication,
                      ),
                    ),
                  if (meeting.meetingType == 'OFFLINE' && meeting.locationText != null)
                    Text('Địa điểm: ${meeting.locationText}'),
                  if (meeting.description != null) Text(meeting.description!),
                  const SizedBox(height: AppSpacing.s3),
                  Text('Người tham gia', style: AppTypography.titleSmall),
                  for (final participant in meeting.participants)
                    ListTile(
                      dense: true,
                      title: Text(
                        participant.companyId.toLowerCase() == own
                            ? (participant == mine
                                  ? 'Bạn'
                                  : 'Doanh nghiệp của bạn · ${participant.accountName ?? 'Người đại diện chưa có tên'}')
                            : '${participant.companyName ?? 'Đối tác'} · ${participant.accountName ?? 'Người đại diện chưa có tên'}',
                      ),
                      trailing: Text(
                        participantResponseLabels[participant.responseStatus] ??
                            participant.responseStatus,
                      ),
                    ),
                  if (state.actionFailure != null)
                    InlineAlert(
                      tone: AlertTone.danger,
                      message: networkingMessage(state.actionFailure!),
                    ),
                  if (meeting.active &&
                      meeting.startsAt?.isAfter(DateTime.now()) == true &&
                      mine?.responseStatus == 'PENDING') ...[
                    LoadingButton(
                      label: 'Đồng ý tham gia',
                      loading: state.busy,
                      onPressed: () => cubit.respond(true),
                    ),
                    OutlinedButton(
                      onPressed: state.busy ? null : () => cubit.respond(false),
                      child: const Text('Từ chối'),
                    ),
                  ],
                  if (meeting.completableAt(DateTime.now()))
                    OutlinedButton(
                      onPressed: state.busy ? null : cubit.complete,
                      child: const Text('Đánh dấu đã diễn ra'),
                    ),
                  if (meeting.active)
                    TextButton(
                      onPressed: state.busy
                          ? null
                          : () async {
                              final confirmed = await showConfirmSheet(
                                context,
                                title: 'Hủy lịch hẹn?',
                                message: 'Lịch hẹn đã hủy không thể khôi phục.',
                                confirmLabel: 'Hủy lịch hẹn',
                              );
                              if (confirmed) await cubit.cancel();
                            },
                      child: const Text('Hủy lịch hẹn'),
                    ),
                  if (mine != null &&
                      (meeting.status == 'PROPOSED' || meeting.status == 'CONFIRMED'))
                    MeetingReschedule(
                      key: ValueKey('reschedule-${meeting.version}'),
                      meeting: meeting,
                      busy: state.busy,
                    ),
                  MeetingHistory(
                    key: ValueKey('history-${meeting.version}'),
                    companyId: ownCompanyId(context),
                    meetingId: meeting.meetingId,
                  ),
                  TextButton(
                    onPressed: () => context.push(networkingConnectionPath(meeting.connectionId)),
                    child: const Text('Về kết nối'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    ),
  );
}
