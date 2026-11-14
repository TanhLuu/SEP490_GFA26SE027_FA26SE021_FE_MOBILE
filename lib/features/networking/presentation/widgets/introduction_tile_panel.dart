part of 'activity_introduction_tile.dart';

class _IntroductionTilePanel extends StatelessWidget {
  const _IntroductionTilePanel({required this.item});

  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final item = this.item;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: const BorderRadius.all(Radius.circular(14)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(textOf(item, 'message'), style: AppTypography.bodyMedium),
      ),
    );
  }
}
