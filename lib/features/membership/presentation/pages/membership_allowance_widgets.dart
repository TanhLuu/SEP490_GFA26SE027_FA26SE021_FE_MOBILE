import '../../../../core/utils/date_format.dart';
import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/network/json_readers.dart';

/// Labels and hints come from Company; package values come from the purchased version.
List<Widget> packageAllowanceWidgets(Object? value, List<Json> fields) {
  final package = jsonObject(value);
  return fields.map<Widget>((field) {
    final key = textOf(field, 'fieldName');
    final amount = package[key];
    final label = amount == 0
        ? 'Không cho dùng'
        : amount == null
        ? key == 'aiQuestionsPerMonth'
              ? 'Theo hạn mức gói hiệp hội'
              : 'Không giới hạn'
        : '$amount ${textOf(field, 'unit')}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            amount == 0 ? Icons.remove_circle_outline_rounded : Icons.check_circle_rounded,
            size: 18,
            color: amount == 0 ? AppColors.textPlaceholder : AppColors.success,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text('${textOf(field, 'name')} · $label', style: AppTypography.bodyMedium),
          ),
        ],
      ),
    );
  }).toList();
}

String usageDescription(Json item) {
  if (item['limit'] == 0) {
    return 'Không cho dùng';
  }
  final limit = item['limit'] == null ? 'Không giới hạn' : item['limit'].toString();
  final unit = textOf(item, 'unit');
  return item['limit'] == null
      ? 'Đã dùng ${item['used'] ?? 0} $unit · Không giới hạn'
      : 'Còn ${item['remaining'] ?? 0}/$limit $unit';
}

/// Benefits in use: name, how much is used, a meter when there is a limit, and when it resets.
class MembershipAllowanceUsageList extends StatelessWidget {
  const MembershipAllowanceUsageList({super.key, required this.usage});
  final List<Json> usage;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: AppRadius.xl,
      border: Border.all(color: AppColors.border),
    ),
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
  final Json item;

  @override
  Widget build(BuildContext context) {
    final used = num.tryParse('${item['used'] ?? 0}') ?? 0;
    final limit = num.tryParse('${item['limit'] ?? ''}');
    final metered = limit != null && limit > 0;
    final resetInstant = item['periodEnd'] is String
        ? DateTime.tryParse(item['periodEnd'] as String)
        : null;
    final reset = resetInstant == null ? null : vietnamWallTime(resetInstant);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(textOf(item, 'name'), style: AppTypography.bodySemiBold)),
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
                minHeight: 6,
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
