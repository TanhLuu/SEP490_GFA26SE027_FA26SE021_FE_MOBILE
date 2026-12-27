part of 'meeting_pages.dart';

class _MeetingDetailView extends StatelessWidget {
  const _MeetingDetailView({
    required this.answer,
    required this.bloc,
    required this.meeting,
    required this.mine,
    required this.onComplete,
    required this.onCancel,
    required this.state,
    required this.who,
  });

  final bool answer;
  final MeetingBloc bloc;
  final Meeting? meeting;
  final MeetingParticipant? mine;
  final void Function()? onComplete;
  final void Function()? onCancel;
  final MeetingState state;
  final String Function(MeetingParticipant participant) who;

  @override
  Widget build(BuildContext context) {
    final meeting = this.meeting, mine = this.mine;
    final editable = mine != null && meeting?.editableAt(DateTime.now()) == true;
    return Scaffold(
      appBar: dLargeTitleBar('Lịch hẹn'),
      // Design D: the answer the meeting is waiting for stays in reach at the bottom.
      bottomNavigationBar: answer
          ? _MeetingAnswerBar(decline: onCancel, bloc: bloc, state: state)
          : null,
      body: RefreshIndicator(
        onRefresh: () => bloc.ask(MeetingLoadRequested()),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            if (state.loading || state.busy) const LinearProgressIndicator(),
            if (state.failure != null)
              FailureNotice(
                failure: state.failure!,
                message: networkingMessage(state.failure!, networkingCopy),
                onRetry: () => bloc.add(MeetingLoadRequested()),
              ),
            if (meeting != null) ...[
              _MeetingHeader(meeting: meeting, mine: mine),
              const SizedBox(height: 20),
              _MeetingFacts(meeting: meeting),
              if (meeting.description != null) ...[
                const DHeading('Nội dung'),
                Text(meeting.description!, style: AppTypography.bodyLarge),
              ],
              const DHeading('Người tham gia'),
              for (final (index, participant) in meeting.participants.indexed)
                _MeetingParticipantRow(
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
              if (mine != null &&
                  (meeting.completableAt(DateTime.now()) || editable && !answer)) ...[
                const DHeading('Thao tác'),
                if (meeting.completableAt(DateTime.now()))
                  DActionRow(
                    icon: Icons.task_alt_rounded,
                    label: 'Đánh dấu đã diễn ra',
                    onTap: onComplete,
                  ),
                if (editable && !answer)
                  DActionRow(
                    icon: Icons.event_busy_outlined,
                    label: 'Hủy lịch hẹn',
                    danger: true,
                    onTap: onCancel,
                  ),
              ],
              if (editable)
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
