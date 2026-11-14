import '../../domain/company_record.dart';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/record_widgets.dart';

/// Stack each value below its label so long contact details never compete for row width.
class CompanyDetails extends StatelessWidget {
  const CompanyDetails({super.key, required this.row, required this.fields});
  final CompanyRecord row;
  final Map<String, String> fields;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (index, entry) in fields.entries.indexed) ...[
        if (index > 0) Divider(height: 1, color: AppColors.border),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(entry.value, style: AppTypography.caption),
              const SizedBox(height: AppSpacing.s1),
              SelectableText(
                row.text(entry.key).isEmpty
                    ? 'Chưa cập nhật'
                    : factValue(entry.key, row.field(entry.key)),
                style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ],
    ],
  );
}
