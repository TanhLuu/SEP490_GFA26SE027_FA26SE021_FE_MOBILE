import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import 'business_home_upcoming_list_content.dart';

class BusinessHomeUpcomingListPanel extends StatelessWidget {
  const BusinessHomeUpcomingListPanel({
    super.key,
    required this.index,
    required this.sorted,
    required this.item,
  });

  final int index;
  final List<({DateTime? date, String detail, String? flag, String path, String title})> sorted;
  final ({DateTime? date, String detail, String? flag, String path, String title}) item;

  @override
  Widget build(BuildContext context) {
    final index = this.index;
    final sorted = this.sorted;
    final item = this.item;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: index == sorted.length - 1
            ? null
            : Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 44,
              child: item.date == null
                  ? Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(Icons.schedule_rounded, size: 22, color: AppColors.textSecondary),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${item.date!.day}',
                          style: AppTypography.titleLarge.copyWith(
                            fontSize: 24,
                            height: 1,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.date!.year == DateTime.now().year
                              ? 'thg ${item.date!.month}'
                              : 'thg ${item.date!.month}/${item.date!.year % 100}',
                          style: AppTypography.caption.copyWith(fontSize: 12),
                        ),
                      ],
                    ),
            ),
            const SizedBox(width: 12),
            BusinessHomeUpcomingListContent(item: item),
          ],
        ),
      ),
    );
  }
}
