part of 'connection_list_workspace.dart';

class _ConnectionWorkspaceSection2 extends StatelessWidget {
  const _ConnectionWorkspaceSection2({
    required this.received,
    required this.tab,
    required this.onChangedCallback0,
  });

  final int received;
  final int tab;

  final void Function(int) onChangedCallback0;

  @override
  Widget build(BuildContext context) {
    final received = this.received;
    final tab = this.tab;
    final onChangedCallback0 = this.onChangedCallback0;
    return SegmentedChoice<int>(
      options: [(0, 'Đối tác'), (1, received > 0 ? 'Lời mời ($received)' : 'Lời mời')],
      selected: tab,
      onChanged: onChangedCallback0,
    );
  }
}
