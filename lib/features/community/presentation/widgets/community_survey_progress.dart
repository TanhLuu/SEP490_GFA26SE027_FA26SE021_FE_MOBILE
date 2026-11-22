import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

import '../../../../app/theme/app_typography.dart';

/// The page in view as short bars with "2/4", in place of a title.
class CommunitySurveyProgress extends StatelessWidget {
  const CommunitySurveyProgress({super.key, required this.answered, required this.total});
  final int answered;
  final int total;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Câu $answered trên $total',
    excludeSemantics: true,
    child: Row(
      children: [
        Expanded(
          child: total > 12
              ? ClipRRect(
                  borderRadius: AppRadius.pill,
                  child: LinearProgressIndicator(value: answered / total, minHeight: 4),
                )
              : Row(
                  children: [
                    for (var i = 0; i < total; i++) ...[
                      if (i > 0) const SizedBox(width: 4),
                      Expanded(
                        child: Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: i < answered ? AppColors.primary : AppColors.border,
                            borderRadius: AppRadius.pill,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
        const SizedBox(width: 12),
        Text(
          '$answered/$total',
          style: AppTypography.bodySemiBold.copyWith(fontSize: 14, color: AppColors.textSecondary),
        ),
      ],
    ),
  );
}
