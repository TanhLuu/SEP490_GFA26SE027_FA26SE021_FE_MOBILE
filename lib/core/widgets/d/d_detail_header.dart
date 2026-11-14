import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';

import '../../../app/theme/app_typography.dart';

/// A detail page's opening: a small line (kind, date), the large title, then the status in its
/// color and any extra line.
class DDetailHeader extends StatelessWidget {
  const DDetailHeader({
    super.key,
    this.eyebrow,
    required this.title,
    this.status,
    this.statusColor,
    this.detail,
  });
  final String? eyebrow;
  final String title;
  final String? status;
  final Color? statusColor;
  final String? detail;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (eyebrow != null) ...[
        Text(eyebrow!, style: AppTypography.bodyMedium.copyWith(fontSize: 14)),
        const SizedBox(height: 6),
      ],
      Semantics(
        header: true,
        child: Text(
          title,
          style: AppTypography.brandTitle.copyWith(
            fontSize: 28,
            height: 34 / 28,
            letterSpacing: -.6,
          ),
        ),
      ),
      if (status != null || detail != null) ...[
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(
            children: [
              if (status != null)
                TextSpan(
                  text: status,
                  style: TextStyle(
                    color: statusColor ?? AppColors.success,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              if (status != null && detail != null) const TextSpan(text: ' · '),
              if (detail != null) TextSpan(text: detail),
            ],
          ),
          style: AppTypography.bodyMedium.copyWith(fontSize: 15),
        ),
      ],
    ],
  );
}
