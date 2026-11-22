part of 'connection_list_workspace.dart';

class _ConnectionTabs extends StatelessWidget {
  const _ConnectionTabs({required this.received, required this.tab, required this.onChanged});

  final int received;
  final int tab;
  final void Function(int) onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedChoice<int>(
      options: [(0, 'Đối tác'), (1, received > 0 ? 'Lời mời ($received)' : 'Lời mời')],
      selected: tab,
      onChanged: onChanged,
    );
  }
}
