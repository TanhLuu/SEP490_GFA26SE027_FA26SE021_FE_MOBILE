part of 'activity_introduction_tile.dart';

class _IntroductionTileActions extends StatelessWidget {
  const _IntroductionTileActions({
    required this.small,
    required this.smallOutline,
    required this.busy,
    required this.onRespond,
  });
  final ButtonStyle small, smallOutline;
  final bool busy;
  final Future<void> Function(bool) onRespond;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      FilledButton(
        style: small,
        onPressed: busy ? null : () => onRespond(true),
        child: const Text('Nhận lời giới thiệu'),
      ),
      const SizedBox(width: 8),
      OutlinedButton(
        style: smallOutline,
        onPressed: busy ? null : () => onRespond(false),
        child: const Text('Từ chối'),
      ),
    ],
  );
}
