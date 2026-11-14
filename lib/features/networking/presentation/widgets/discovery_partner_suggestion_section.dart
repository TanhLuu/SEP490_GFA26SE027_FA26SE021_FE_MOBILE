import 'trade_conditions.dart';

import 'recommendation_explanation.dart';
import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_models.dart';

import '../networking_paths.dart';

import 'discovery_partner_suggestion_content.dart';

class DiscoveryPartnerSuggestionSection extends StatelessWidget {
  const DiscoveryPartnerSuggestionSection({
    super.key,
    required this.semantic,
    required this.score,
    required this.item,
    required this.generatedAt,
    required this.needId,
    required this.tenantId,
    required this.refreshing,
  });

  final bool semantic;
  final String score;
  final RecommendedCompany item;
  final DateTime? generatedAt;
  final String needId;
  final String tenantId;
  final bool refreshing;

  @override
  Widget build(BuildContext context) {
    final semantic = this.semantic;
    final score = this.score;
    final item = this.item;
    final generatedAt = this.generatedAt;
    final needId = this.needId;
    final tenantId = this.tenantId;
    final refreshing = this.refreshing;
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                semantic ? 'Độ liên quan nội dung' : 'Điểm trùng khớp từ khóa',
                style: AppTypography.caption,
              ),
              const Spacer(),
              Text(
                semantic ? '$score / 1' : score,
                style: AppTypography.bodySemiBold.copyWith(fontSize: 14),
              ),
            ],
          ),
          if (semantic) ...[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: AppRadius.pill,
              child: LinearProgressIndicator(
                value: item.score.clamp(0, 1).toDouble(),
                minHeight: 6,
                backgroundColor: AppColors.border,
                color: AppColors.link,
              ),
            ),
          ],
          if (item.relatedPost != null) ...[
            const SizedBox(height: 12),
            DiscoveryPartnerSuggestionContent(item: item),
          ],
          TradeConditionList(conditions: item.conditions),
          RecommendationExplanation(
            key: ValueKey('${item.company.companyId}:$generatedAt'),
            company: ownCompanyId(context),
            need: needId,
            tenant: tenantId,
            partner: item.company.companyId,
            snapshot: '$generatedAt:${item.score}:${item.relatedPost?.id}',
            enabled: !refreshing,
            fallback:
                'Nội dung doanh nghiệp có liên quan đến nhu cầu của bài đăng. Cần trao đổi thêm về giá, số lượng và khả năng đáp ứng.',
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => context.push(networkingCompanyPath(item.company.companyId)),
            child: const Text('Xem doanh nghiệp'),
          ),
        ],
      ),
    );
  }
}
