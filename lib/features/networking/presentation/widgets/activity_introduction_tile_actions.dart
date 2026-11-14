import 'package:flutter/material.dart';

import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/d_list.dart';

import '../../../../core/widgets/record_widgets.dart';

import 'activity_introduction_tile.dart';
import 'activity_party.dart';

class ActivityIntroductionTileActions extends StatelessWidget {
  const ActivityIntroductionTileActions({
    super.key,
    required this.from,
    required this.own,
    required this.widget,
    required this.item,
    required this.to,
    required this.label,
    required this.status,
  });

  final String from;
  final String own;
  final ActivityIntroductionTile widget;
  final Map<String, dynamic> item;
  final String to;
  final (String, StatusTone)? label;
  final String status;

  @override
  Widget build(BuildContext context) {
    final from = this.from;
    final own = this.own;
    final widget = this.widget;
    final item = this.item;
    final to = this.to;
    final label = this.label;
    final status = this.status;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            children: [
              ActivityParty(
                id: from,
                own: own,
                tenantId: widget.tenantId,
                name: item['fromCompanyName'],
              ),
              const Icon(Icons.arrow_forward_rounded, size: 16),
              ActivityParty(
                id: to,
                own: own,
                tenantId: widget.tenantId,
                name: item['toCompanyName'],
              ),
            ],
          ),
        ),
        Text(
          label?.$1 ?? status,
          style: AppTypography.bodySemiBold.copyWith(
            fontSize: 14,
            color: dStatusColor(status == 'SENT' ? 'PENDING' : status),
          ),
        ),
      ],
    );
  }
}
