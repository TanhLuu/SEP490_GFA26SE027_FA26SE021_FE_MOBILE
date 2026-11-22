import 'package:flutter/material.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_models.dart';

class CompanyCardHeadline extends StatelessWidget {
  const CompanyCardHeadline({super.key, required this.company});

  final CompanyProfile company;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            company.displayName,
            style: AppTypography.bodyLarge.copyWith(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          if (company.industries.isNotEmpty)
            Text(company.industries.join(' · '), style: AppTypography.caption),
          if (company.description?.isNotEmpty == true)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                company.description!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyMedium.copyWith(fontSize: 14),
              ),
            ),
        ],
      ),
    );
  }
}
