import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_models.dart';

class PartnerSuggestionBadge extends StatelessWidget {
  const PartnerSuggestionBadge({super.key, required this.item, required this.match});

  final RecommendedCompany item;
  final String match;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          item.isBasic ? Icons.manage_search_rounded : Icons.auto_awesome_rounded,
          size: 15,
          color: item.isBasic ? AppColors.warningText : AppColors.link,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            item.isBasic ? 'TỪ KHÓA · CHƯA KIỂM TRA SẢN PHẨM' : 'AI ĐÃ SÀNG LỌC SẢN PHẨM',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.eyebrow.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: .5,
              color: item.isBasic ? AppColors.warningText : AppColors.link,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            match,
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(
              color: AppColors.textStrong,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
