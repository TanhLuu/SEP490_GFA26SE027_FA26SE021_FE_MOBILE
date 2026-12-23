import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';
import '../../domain/networking_models.dart';

const _labels = {
  'PRICE': 'Giá',
  'QUANTITY': 'Số lượng',
  'MIN_ORDER': 'Đơn tối thiểu',
  'TIME': 'Thời gian',
  'SPEC': 'Quy cách',
  'LOCATION': 'Khu vực',
};
const _statuses = {'MET': 'Đạt', 'NOT_MET': 'Chưa đạt', 'UNKNOWN': 'Chưa so được'};

/// "Đạt: giá, số lượng · Chưa đạt: thời gian"; terms without enough data are left out.
String? tradeConditionSummary(List<TradeCondition> conditions) {
  String named(String status) => [
    for (final c in conditions)
      if (c.status == status) ?_labels[c.code]?.toLowerCase(),
  ].join(', ');
  final met = named('MET'), unmet = named('NOT_MET');
  final parts = [if (met.isNotEmpty) 'Đạt: $met', if (unmet.isNotEmpty) 'Chưa đạt: $unmet'];
  return parts.isEmpty ? null : parts.join(' · ');
}

Color _color(String status) => switch (status) {
  'MET' => AppColors.successText,
  'NOT_MET' => AppColors.warningText,
  _ => AppColors.textMuted,
};

/// Trade terms of the partner's related post compared with the user's post, never summed into a
/// percentage. Missing or unconvertible data reads "Chưa so được".
class TradeConditionList extends StatelessWidget {
  const TradeConditionList({super.key, required this.conditions});
  final List<TradeCondition> conditions;

  @override
  Widget build(BuildContext context) {
    final known = conditions
        .where((x) => _labels.containsKey(x.code) && _statuses.containsKey(x.status))
        .toList();
    if (known.isEmpty) return const SizedBox.shrink();
    // Design D: one quiet group; each term on a line with its state in colour at the end.
    return Semantics(
      container: true,
      label: 'Đối chiếu điều kiện giao dịch',
      child: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Material(
          color: AppColors.card,
          borderRadius: AppRadius.md,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, condition) in known.indexed) ...[
                if (index > 0) Divider(height: 1, indent: 12, color: AppColors.border),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _labels[condition.code]!,
                              style: AppTypography.bodySemiBold.copyWith(fontSize: 14),
                            ),
                          ),
                          Icon(
                            switch (condition.status) {
                              'MET' => Icons.check_circle_rounded,
                              'NOT_MET' => Icons.error_outline_rounded,
                              _ => Icons.help_outline_rounded,
                            },
                            size: 16,
                            color: _color(condition.status),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _statuses[condition.status]!,
                            style: AppTypography.bodySemiBold.copyWith(
                              fontSize: 13,
                              color: _color(condition.status),
                            ),
                          ),
                        ],
                      ),
                      if (condition.detail.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(condition.detail, style: AppTypography.caption),
                        ),
                    ],
                  ),
                ),
              ],
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                child: Text(
                  'So theo thông tin hai bên đã khai báo, bạn nên hỏi lại trước khi chốt.',
                  style: AppTypography.caption,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
