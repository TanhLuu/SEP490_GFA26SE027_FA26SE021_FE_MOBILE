part of 'meeting_pages.dart';

class _MeetingAnswerBar extends StatelessWidget {
  const _MeetingAnswerBar({required this.bloc, required this.state});

  final MeetingBloc bloc;
  final MeetingState state;

  @override
  Widget build(BuildContext context) {
    return DActionBar(
      secondary: OutlinedButton(
        onPressed: state.busy ? null : () => bloc.add(const MeetingRespondRequested(false)),
        child: const Text('Từ chối'),
      ),
      primary: LoadingButton(
        label: 'Đồng ý tham gia',
        loading: state.busy,
        onPressed: () => bloc.add(const MeetingRespondRequested(true)),
      ),
    );
  }
}
