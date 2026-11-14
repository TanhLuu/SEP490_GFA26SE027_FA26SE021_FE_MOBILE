part of 'activity_introduction_tile.dart';

class _IntroductionTileContent extends StatelessWidget {
  const _IntroductionTileContent({
    required this.businessIntroducer,
    required this.introducer,
    required this.widget,
    required this.introducerName,
    required this.mine,
  });

  final bool businessIntroducer;
  final String introducer;
  final ActivityIntroductionTile widget;
  final dynamic introducerName;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final businessIntroducer = this.businessIntroducer;
    final introducer = this.introducer;
    final widget = this.widget;
    final introducerName = this.introducerName;
    final mine = this.mine;
    return Wrap(
      spacing: AppSpacing.s1,
      runSpacing: AppSpacing.s1,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('Giới thiệu bởi:', style: AppTypography.caption),
        if (businessIntroducer && introducer.isNotEmpty)
          CompanyName(
            tenantId: widget.tenantId,
            companyId: introducer,
            name: introducerName is String ? introducerName : null,
            style: AppTypography.bodySemiBold,
          )
        else
          Text('Chưa có thông tin người giới thiệu', style: AppTypography.caption),
        if (mine) Text('(bạn giới thiệu)', style: AppTypography.caption),
      ],
    );
  }
}
