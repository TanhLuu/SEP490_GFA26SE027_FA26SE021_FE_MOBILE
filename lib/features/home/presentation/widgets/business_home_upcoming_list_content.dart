import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

class BusinessHomeUpcomingListContent extends StatelessWidget {
  const BusinessHomeUpcomingListContent({super.key, required this.item});

  final ({DateTime? date, String detail, String? flag, String path, String title}) item;

  @override
  Widget build(BuildContext context) {
    final item = this.item;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodyLarge.copyWith(
              fontSize: 17,
              height: 23 / 17,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text.rich(
            TextSpan(
              text: item.detail,
              children: [
                if (item.flag != null)
                  TextSpan(
                    text: ' · ${item.flag}',
                    style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w600),
                  ),
              ],
            ),
            style: AppTypography.bodyMedium.copyWith(fontSize: 14),
          ),
        ],
      ),
    );
  }
}
