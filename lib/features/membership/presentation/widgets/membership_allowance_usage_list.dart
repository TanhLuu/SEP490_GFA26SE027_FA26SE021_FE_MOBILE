import '../../domain/package_offer.dart';

import '../../domain/allowance_field.dart';
import '../../domain/allowance_usage.dart';
import '../../../../core/utils/date_format.dart';
import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';

/// Labels and hints come from Company; package values come from the purchased version.
List<Widget> packageAllowanceWidgets(PackageOffer value, List<AllowanceField> fields) {
  final package = value;
  return fields.map<Widget>((field) {
    final key = field.fieldName;
    // Company also sends what a member really gets once the association's platform plan caps the package.
    final amount = key == 'aiQuestionsPerMonth'
        ? package.allowanceValue('effectiveAiQuestionsPerMonth') ?? package.allowanceValue(key)
        : package.allowanceValue(key);
    final label = amount == 0
        ? 'Không cho dùng'
        : amount == null
        ? key == 'aiQuestionsPerMonth'
              ? 'Theo hạn mức gói hiệp hội'
              : 'Không giới hạn'
        : '$amount ${field.unit}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text('${field.name} · $label', style: AppTypography.bodyMedium)),
        ],
      ),
    );
  }).toList();
}

String usageDescription(AllowanceUsage item) {
  if (item.limit == 0) {
    return 'Không cho dùng';
  }
  final limit = item.limit == null ? 'Không giới hạn' : item.limit.toString();
  final unit = item.unit;
  return item.limit == null
      ? 'Đã dùng ${item.used ?? 0} $unit · Không giới hạn'
      : 'Còn ${item.remaining ?? 0}/$limit $unit';
}

/// Benefits in use: name, how much is used, a meter when there is a limit, and when it resets.
class MembershipAllowanceUsageList extends StatelessWidget {
  const MembershipAllowanceUsageList({super.key, required this.usage});
  final List<AllowanceUsage> usage;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: AppColors.card, borderRadius: AppRadius.xl),
    child: Column(
      children: [
        for (var i = 0; i < usage.length; i++) ...[
          if (i > 0) Divider(height: 1, color: AppColors.border),
          _UsageRow(item: usage[i]),
        ],
      ],
    ),
  );
}

class _UsageRow extends StatelessWidget {
  const _UsageRow({required this.item});
  final AllowanceUsage item;

  @override
  Widget build(BuildContext context) {
    final used = num.tryParse('${item.used ?? 0}') ?? 0;
    final limit = num.tryParse('${item.limit ?? ''}');
    final metered = limit != null && limit > 0;
    final resetInstant = item.periodEnd is String
        ? DateTime.tryParse(item.periodEnd as String)
        : null;
    final reset = resetInstant == null ? null : vietnamWallTime(resetInstant);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text(item.name, style: AppTypography.bodySemiBold),
              if (reset != null)
                Text(
                  'Làm mới ${reset.day.toString().padLeft(2, '0')}/${reset.month.toString().padLeft(2, '0')}',
                  style: AppTypography.caption,
                ),
            ],
          ),
          const SizedBox(height: 2),
          Text(usageDescription(item), style: AppTypography.caption),
          if (metered) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: AppRadius.pill,
              child: LinearProgressIndicator(
                value: (used / limit).clamp(0, 1).toDouble(),
                minHeight: 3,
                color: used >= limit ? AppColors.warning : AppColors.primary,
                backgroundColor: AppColors.subtle,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
