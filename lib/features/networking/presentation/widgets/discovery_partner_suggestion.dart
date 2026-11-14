import 'package:bizconnect_mobile/features/company/company_api.dart';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_models.dart';

import 'discovery_new_tag.dart';
import 'discovery_partner_suggestion_section.dart';

/// The AI's assessment of one suggested partner: identity, how well it matches, the related post
/// and terms, the AI's reasons and the way to the company.
class DiscoveryPartnerSuggestion extends StatelessWidget {
  const DiscoveryPartnerSuggestion({
    super.key,
    required this.item,
    required this.needId,
    required this.tenantId,
    required this.generatedAt,
    required this.refreshing,
  });
  final RecommendedCompany item;
  final String needId;
  final String tenantId;
  final DateTime? generatedAt;
  final bool refreshing;

  @override
  Widget build(BuildContext context) {
    final semantic = item.scoreKind == 'EMBEDDING_COSINE';
    final score = item.score.toStringAsFixed(semantic ? 2 : 3).replaceAll('.', ',');
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: AppColors.card,
        borderRadius: AppRadius.xl,
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 6, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CompanyAvatar(
                    companyId: item.company.companyId,
                    name: item.company.displayName,
                    size: 44,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text('#${item.rank}', style: AppTypography.caption),
                            if (item.isNew) ...[const SizedBox(width: 8), const DiscoveryNewTag()],
                          ],
                        ),
                        Text(
                          item.company.displayName,
                          style: AppTypography.bodyLarge.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (item.company.industries.isNotEmpty)
                          Text(item.company.industries.join(' · '), style: AppTypography.caption),
                      ],
                    ),
                  ),
                ],
              ),
              DiscoveryPartnerSuggestionSection(
                semantic: semantic,
                score: score,
                item: item,
                generatedAt: generatedAt,
                needId: needId,
                tenantId: tenantId,
                refreshing: refreshing,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
