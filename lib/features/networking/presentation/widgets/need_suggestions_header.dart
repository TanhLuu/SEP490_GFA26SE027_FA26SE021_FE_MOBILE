import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';

import '../pages/discovery_pages_helpers.dart';

class NeedSuggestionsHeader extends StatelessWidget {
  const NeedSuggestionsHeader({super.key, required this.summary});

  final NeedRecommendationsSummary summary;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          (needTypeLabels[summary.needType] ?? summary.needType).toUpperCase(),
          style: AppTypography.eyebrow.copyWith(
            fontWeight: FontWeight.w700,
            color: discoveryKindColor(summary.needType),
          ),
        ),
        const Spacer(),
        if (summary.newCount > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.successSurface,
              borderRadius: AppRadius.pill,
            ),
            child: Text(
              '${summary.newCount} đối tác mới',
              style: AppTypography.caption.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.successText,
              ),
            ),
          ),
      ],
    );
  }
}
