import 'trade_condition_list.dart';

import 'recommendation_explanation.dart';
import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_models.dart';

import '../networking_paths.dart';
import '../networking_identity.dart';

import 'related_post_card.dart';

class PartnerScoreBreakdown extends StatelessWidget {
  const PartnerScoreBreakdown({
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
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                semantic
                    ? 'Độ liên quan nội dung'
                    : item.isBasic
                    ? 'Gợi ý cơ bản (AI tạm ngưng)'
                    : 'Điểm trùng khớp từ khóa',
                style: AppTypography.caption,
              ),
              const Spacer(),
              Text(
                semantic || item.isBasic ? '$score / 1' : score,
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
            RelatedPostCard(item: item, tenantId: tenantId),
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
            onPressed: () =>
                context.push(networkingCompanyPath(item.company.companyId, tenantId: tenantId)),
            child: const Text('Xem doanh nghiệp'),
          ),
        ],
      ),
    );
  }
}
