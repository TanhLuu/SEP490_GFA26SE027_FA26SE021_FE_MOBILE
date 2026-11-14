part of 'meeting_pages.dart';

class _MeetingAnswerBar extends StatelessWidget {
  const _MeetingAnswerBar({required this.cubit, required this.state});

  final MeetingCubit cubit;
  final MeetingState state;

  @override
  Widget build(BuildContext context) {
    return DActionBar(
      secondary: OutlinedButton(
        onPressed: state.busy ? null : () => cubit.respond(false),
        child: const Text('Từ chối'),
      ),
      primary: LoadingButton(
        label: 'Đồng ý tham gia',
        loading: state.busy,
        onPressed: () => cubit.respond(true),
      ),
    );
  }
}
