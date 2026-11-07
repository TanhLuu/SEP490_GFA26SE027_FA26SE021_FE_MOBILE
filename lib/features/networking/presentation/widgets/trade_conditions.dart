import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/app_ui.dart';
import '../../domain/networking_models.dart';

const _labels = {
  'PRICE': 'Giá',
  'QUANTITY': 'Số lượng',
  'MIN_ORDER': 'Đơn tối thiểu',
  'TIME': 'Thời gian',
};
const _statuses = {
  'MET': ('Đáp ứng', StatusTone.success),
  'NOT_MET': ('Không đáp ứng', StatusTone.warning),
  'UNKNOWN': ('Chưa đủ thông tin', StatusTone.neutral),
};

/// Trade terms of the partner's related post compared with the user's post, shown apart from the
/// relevance score and never summed into a percentage. Missing data reads "Chưa đủ thông tin".
class TradeConditionList extends StatelessWidget {
  const TradeConditionList({super.key, required this.conditions});
  final List<TradeCondition> conditions;

  @override
  Widget build(BuildContext context) {
    final known = conditions
        .where((x) => _labels.containsKey(x.code) && _statuses.containsKey(x.status))
        .toList();
    if (known.isEmpty) return const SizedBox.shrink();
    return Semantics(
      container: true,
      label: 'Đối chiếu điều kiện giao dịch',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final condition in known)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 104,
                        child: Text(
                          _labels[condition.code]!,
                          style: AppTypography.bodySemiBold.copyWith(fontSize: 13),
                        ),
                      ),
                      StatusBadge(
                        label: _statuses[condition.status]!.$1,
                        tone: _statuses[condition.status]!.$2,
                      ),
                    ],
                  ),
                  if (condition.detail.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(left: 104, top: 2),
                      child: Text(condition.detail, style: AppTypography.caption),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
