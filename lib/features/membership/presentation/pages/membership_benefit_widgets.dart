import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/network/json_readers.dart';

/// What a package includes, one line each: a check for included benefits, a dash otherwise.
List<Widget> packageBenefitWidgets(Object? value, List<Json> definitions) =>
    jsonRows(value).map<Widget>((item) {
      final matches = definitions.where((definition) => definition['code'] == item['benefitCode']);
      final definition = matches.isEmpty ? <String, dynamic>{} : matches.first;
      final rawName = textOf(definition, 'name');
      final name = rawName.isEmpty ? 'Quyền lợi chưa có mô tả' : rawName;
      final unit = textOf(definition, 'unit');
      final included = item['included'] == true;
      final limit = !included
          ? 'Không có trong gói'
          : item['limitValue'] == null
          ? 'Không giới hạn'
          : '${item['limitValue']} $unit';
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(
                included ? Icons.check_circle_rounded : Icons.remove_circle_outline_rounded,
                size: 18,
                color: included ? AppColors.success : AppColors.textPlaceholder,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '$name · $limit',
                style: AppTypography.bodyMedium.copyWith(
                  color: included ? AppColors.textPrimary : AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      );
    }).toList();

String usageDescription(Json item) {
  if (item['included'] != true) {
    return 'Không có trong gói';
  }
  final limit = item['limit'] == null ? 'Không giới hạn' : item['limit'].toString();
  final unit = textOf(item, 'unit');
  return 'Đã dùng ${item['used'] ?? 0} / $limit $unit';
}

/// Benefits in use: name, how much is used, a meter when there is a limit, and when it resets.
class MembershipBenefitUsageList extends StatelessWidget {
  const MembershipBenefitUsageList({super.key, required this.usage});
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
    final metered = item['included'] == true && limit != null && limit > 0;
    final reset = item['periodEnd'] is String
        ? DateTime.tryParse(item['periodEnd'] as String)?.toLocal()
        : null;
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
