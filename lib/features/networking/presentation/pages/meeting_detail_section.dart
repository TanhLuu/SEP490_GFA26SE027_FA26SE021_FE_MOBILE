part of 'meeting_pages.dart';

class _MeetingDetailSection extends StatelessWidget {
  const _MeetingDetailSection({required this.cubit, required this.state});

  final MeetingCubit cubit;

  final MeetingState state;

  @override
  Widget build(BuildContext context) {
    final cubit = this.cubit;
    final state = this.state;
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
