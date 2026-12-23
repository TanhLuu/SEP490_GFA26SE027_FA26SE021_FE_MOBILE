import 'package:bizconnect_mobile/features/company/company_api.dart';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_models.dart';

import '../networking_identity.dart';
import 'discovery_new_tag.dart';
import 'recommendation_explanation.dart';
import 'related_post_card.dart';
import 'suggestion_actions.dart';
import 'trade_condition_list.dart';

/// One suggested partner in full: who it is, its post, the trade terms compared, the AI's reasons
/// and the way to connect.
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
  Widget build(BuildContext context) => Column(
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
          if (item.isNew) const DiscoveryNewTag(),
        ],
      ),
      if (item.relatedPost != null) ...[
        const SizedBox(height: 12),
        RelatedPostCard(post: item.relatedPost!, tenantId: tenantId),
      ],
      if (item.isBasic) ...[
        const SizedBox(height: 8),
        Text(
          'Tìm theo từ khóa, AI chưa kiểm tra sản phẩm. Bạn nên hỏi lại mặt hàng, quy cách và khả năng đáp ứng.',
          style: AppTypography.caption.copyWith(color: AppColors.warningText),
        ),
      ],
      TradeConditionList(conditions: item.conditions),
      if (!item.isBasic)
        RecommendationExplanation(
          key: ValueKey('${item.company.companyId}:$generatedAt'),
          company: ownCompanyId(context),
          need: needId,
          tenant: tenantId,
          partner: item.company.companyId,
          snapshot: '$generatedAt:${item.score}:${item.relatedPost?.id}',
          enabled: !refreshing,
          fallback:
              'AI đã sàng lọc cặp bài theo sản phẩm. Hãy xác nhận quy cách và khả năng đáp ứng trực tiếp với đối tác.',
        ),
      const SizedBox(height: 14),
      SuggestionActions(item: item, tenantId: tenantId),
    ],
  );
}
