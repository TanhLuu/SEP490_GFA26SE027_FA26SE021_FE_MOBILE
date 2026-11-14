import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_models.dart';

class DiscoveryPartnerCardActions extends StatelessWidget {
  const DiscoveryPartnerCardActions({super.key, required this.item, required this.match});

  final RecommendedCompany item;
  final String match;

  @override
  Widget build(BuildContext context) {
    final item = this.item;
    final match = this.match;
    return Row(
      children: [
        Icon(Icons.auto_awesome_rounded, size: 15, color: AppColors.link),
        const SizedBox(width: 6),
        Text(
          item.isNew ? 'GỢI Ý MỚI' : 'AI GỢI Ý',
          style: AppTypography.eyebrow.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: .5,
            color: AppColors.link,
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
