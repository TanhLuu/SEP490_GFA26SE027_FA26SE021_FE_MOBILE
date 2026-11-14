part of 'meeting_pages.dart';

class _MeetingDetailSection3 extends StatelessWidget {
  const _MeetingDetailSection3({
    required this.answer,
    required this.cubit,
    required this.meeting,
    required this.mine,
    required this.onRefreshCallback0,
    required this.onRetryCallback1,
    required this.onTapCallback2,
    required this.onTapCallback3,
    required this.state,
    required this.who,
  });

  final bool answer;
  final MeetingCubit cubit;
  final Meeting? meeting;
  final MeetingParticipant? mine;

  final Future<void> Function() onRefreshCallback0;

  final void Function()? onRetryCallback1;

  final void Function()? onTapCallback2;

  final void Function()? onTapCallback3;

  final MeetingState state;

  final String Function(MeetingParticipant participant) who;

  @override
  Widget build(BuildContext context) {
    final meeting = this.meeting, mine = this.mine;
    return Scaffold(
      appBar: AppBar(),
      // Design D: the answer the meeting is waiting for stays in reach at the bottom.
      bottomNavigationBar: answer ? _MeetingDetailSection(cubit: cubit, state: state) : null,
      body: RefreshIndicator(
        onRefresh: onRefreshCallback0,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            if (state.loading || state.busy) const LinearProgressIndicator(),
            if (state.failure != null)
              FailureNotice(
                failure: state.failure!,
                message: networkingMessage(state.failure!, networkingCopy),
                onRetry: onRetryCallback1,
              ),
            if (meeting != null) ...[
              _MeetingDetailSection2(meeting: meeting, mine: mine),
              const SizedBox(height: 20),
              _MeetingDetailContent(meeting: meeting),
              if (meeting.description != null) ...[
                const DHeading('Nội dung'),
                Text(meeting.description!, style: AppTypography.bodyLarge),
              ],
              const DHeading('Người tham gia'),
              for (final (index, participant) in meeting.participants.indexed)
                _MeetingDetailDetails(
                  participant: participant,
                  index: index,
                  meeting: meeting,
                  who: who,
                ),
              if (state.actionFailure != null) ...[
                const SizedBox(height: 12),
                InlineAlert(
                  tone: AlertTone.danger,
                  message: networkingMessage(state.actionFailure!),
                ),
              ],
              if (meeting.completableAt(DateTime.now()) || meeting.active) ...[
                const DHeading('Thao tác'),
                if (meeting.completableAt(DateTime.now()))
                  DActionRow(
                    icon: Icons.task_alt_rounded,
                    label: 'Đánh dấu đã diễn ra',
                    onTap: onTapCallback2,
                  ),
                if (meeting.active)
                  DActionRow(
                    icon: Icons.event_busy_outlined,
                    label: 'Hủy lịch hẹn',
                    danger: true,
                    onTap: onTapCallback3,
                  ),
              ],
              if (mine != null && (meeting.status == 'PROPOSED' || meeting.status == 'CONFIRMED'))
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
            ],
          ],
        ),
      ),
    );
  }
}
