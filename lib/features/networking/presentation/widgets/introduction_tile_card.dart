part of 'activity_introduction_tile.dart';

class _IntroductionTileCard extends StatelessWidget {
  const _IntroductionTileCard({
    required this.onRespond,
    required this.from,
    required this.own,
    required this.widget,
    required this.item,
    required this.to,
    required this.label,
    required this.status,
    required this.businessIntroducer,
    required this.introducer,
    required this.introducerName,
    required this.mine,
    required this.error,
    required this.recipient,
    required this.small,
    required this.busy,
    required this.smallOutline,
    required this.involved,
    required this.onPressedCallback0,
  });

  final Future<void> Function(bool) onRespond;
  final String from;
  final String own;
  final ActivityIntroductionTile widget;
  final Map<String, dynamic> item;
  final String to;
  final (String, StatusTone)? label;
  final String status;
  final bool businessIntroducer;
  final String introducer;
  final dynamic introducerName;
  final bool mine;
  final String? error;
  final bool recipient;
  final ButtonStyle small;
  final bool busy;
  final ButtonStyle smallOutline;
  final bool involved;

  final void Function()? onPressedCallback0;

  @override
  Widget build(BuildContext context) {
    final from = this.from;
    final own = this.own;
    final widget = this.widget;
    final item = this.item;
    final to = this.to;
    final label = this.label;
    final status = this.status;
    final businessIntroducer = this.businessIntroducer;
    final introducer = this.introducer;
    final introducerName = this.introducerName;
    final mine = this.mine;
    final error = this.error;
    final recipient = this.recipient;
    final small = this.small;
    final busy = this.busy;
    final smallOutline = this.smallOutline;
    final involved = this.involved;
    final onPressedCallback0 = this.onPressedCallback0;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            ActivityIntroductionTileActions(
              from: from,
              own: own,
              widget: widget,
              item: item,
              to: to,
              label: label,
              status: status,
            ),
            _IntroductionTileContent(
              businessIntroducer: businessIntroducer,
              introducer: introducer,
              widget: widget,
              introducerName: introducerName,
              mine: mine,
            ),
            Text(when(DateTime.tryParse(textOf(item, 'createdAt'))), style: AppTypography.caption),
            if (textOf(item, 'message').isNotEmpty) _IntroductionTilePanel(item: item),
            if (error != null) InlineAlert(tone: AlertTone.danger, message: error),
            if (recipient && status == 'SENT')
              _IntroductionTileActions(
                onRespond: onRespond,
                small: small,
                busy: busy,
                smallOutline: smallOutline,
              ),
            if (involved && status == 'ACCEPTED')
              OutlinedButton(
                style: smallOutline,
                onPressed: onPressedCallback0,
                child: const Text('Gửi lời mời kết nối từ lời giới thiệu'),
              ),
          ],
        ),
      ),
    );
  }
}
