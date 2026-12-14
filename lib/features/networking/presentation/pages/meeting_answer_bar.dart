part of 'meeting_pages.dart';

class _MeetingAnswerBar extends StatelessWidget {
  const _MeetingAnswerBar({required this.decline, required this.bloc, required this.state});

  final VoidCallback? decline;
  final MeetingBloc bloc;
  final MeetingState state;

  @override
  Widget build(BuildContext context) {
    final meeting = state.meeting!;
    return DActionBar(
      secondary: OutlinedButton(onPressed: decline, child: const Text('Từ chối')),
      primary: LoadingButton(
        label: 'Đồng ý tham gia',
        loading: state.busy,
        onPressed: () async {
          if (await confirmMeetingOverlap(
                context,
                meeting.startsAt!,
                meeting.endsAt!,
                excluding: meeting.meetingId,
              ) &&
              context.mounted &&
              bloc.state.meeting?.version == meeting.version) {
            bloc.add(const MeetingAcceptRequested());
          }
        },
      ),
    );
  }
}
