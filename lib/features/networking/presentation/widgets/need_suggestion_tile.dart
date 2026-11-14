import 'package:bizconnect_mobile/features/company/company_api.dart';

import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_radius.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_models.dart';

import '../networking_paths.dart';

import 'discovery_new_tag.dart';

class DiscoveryNeedSuggestionsCardContent extends StatelessWidget {
  const DiscoveryNeedSuggestionsCardContent({super.key, required this.item});

  final RecommendedCompany item;

  @override
  Widget build(BuildContext context) {
    final item = this.item;
    return InkWell(
      borderRadius: AppRadius.md,
      onTap: () => context.push(networkingCompanyPath(item.company.companyId)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            CompanyAvatar(
              companyId: item.company.companyId,
              name: item.company.displayName,
              size: 36,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                item.company.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyLarge,
              ),
            ),
            if (item.isNew) const DiscoveryNewTag(),
            Text('#${item.rank}', style: AppTypography.caption),
          ],
        ),
      ),
    );
  }
}
