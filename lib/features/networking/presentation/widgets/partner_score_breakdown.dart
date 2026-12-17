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
                    ? 'Mức trùng từ khóa'
                    : 'Mức khớp từ khóa',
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
          if (item.isBasic) ...[
            const SizedBox(height: 8),
            Text(
              'Gợi ý được xếp theo từ khóa, chưa được AI kiểm tra sản phẩm và chưa có nhận xét AI. Hãy xác nhận mặt hàng, quy cách và khả năng đáp ứng với đối tác.',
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
