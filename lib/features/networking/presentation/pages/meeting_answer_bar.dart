part of 'meeting_pages.dart';

class _MeetingAnswerBar extends StatelessWidget {
  const _MeetingAnswerBar({required this.bloc, required this.state});

  final MeetingBloc bloc;
  final MeetingState state;

  @override
  Widget build(BuildContext context) {
    // Not taking part is "Hủy lịch hẹn" under Thao tác, the same single cancelled state for both sides.
    return DActionBar(
      primary: LoadingButton(
        label: 'Đồng ý tham gia',
        loading: state.busy,
        onPressed: () => bloc.add(const MeetingAcceptRequested()),
      ),
    );
  }
}
