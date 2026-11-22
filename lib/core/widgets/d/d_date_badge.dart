import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';

import '../../../app/theme/app_typography.dart';

/// The day and month of a date as a small column at the start of a row.
class DDateBadge extends StatelessWidget {
  const DDateBadge(this.date, {super.key});
  final DateTime? date;

  @override
  Widget build(BuildContext context) {
    final day = date?.toLocal();
    return SizedBox(
      width: 44,
      child: day == null
          ? Icon(Icons.schedule_rounded, color: AppColors.textSecondary)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${day.day}',
                  style: AppTypography.titleLarge.copyWith(
                    fontSize: 24,
                    height: 1,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  day.year == DateTime.now().year
                      ? 'thg ${day.month}'
                      : 'thg ${day.month}/${day.year % 100}',
                  style: AppTypography.caption.copyWith(fontSize: 12),
                ),
              ],
            ),
    );
  }
}
