import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_models.dart';

import '../networking_paths.dart';

import '../pages/discovery_pages_helpers.dart';
import 'market_post_card.dart';

/// One own post with the top partner posts suggested for it and the way to all of them.
class DiscoveryNeedSuggestionsCard extends StatelessWidget {
  const DiscoveryNeedSuggestionsCard({super.key, required this.summary, required this.tenantId});
  final NeedRecommendationsSummary summary;
  final String tenantId;

  @override
  Widget build(BuildContext context) {
    final list = summary.recommendations;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  summary.needType == 'BUY' ? 'Bài mua của bạn' : 'Bài bán của bạn',
                  style: AppTypography.caption.copyWith(
                    fontWeight: FontWeight.w600,
                    color: discoveryKindColor(summary.needType),
                  ),
                ),
              ),
              if (summary.newCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.successSurface,
                    borderRadius: AppRadius.pill,
                  ),
                  child: Text(
                    '${summary.newCount} gợi ý mới',
                    style: AppTypography.caption.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.successText,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            summary.title,
            style: AppTypography.bodyLarge.copyWith(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          if (list.pending)
            Text('Hệ thống đang chuẩn bị gợi ý cho bài đăng này.', style: AppTypography.bodyMedium)
          else if (list.items.isEmpty)
            Text(
              'Chưa tìm thấy doanh nghiệp phù hợp. Thử bổ sung từ khóa về sản phẩm, dịch vụ '
              'hoặc ngành nghề trong mô tả.',
              style: AppTypography.bodyMedium,
            )
          else
            for (final item in list.items)
              MarketPostCard.suggestion(
                item,
                onTap: () => discoveryShowPartnerAssessment(
                  context,
                  needId: summary.businessNeedId,
                  needTitle: summary.title,
                  item: item,
                  tenantId: tenantId,
                  generatedAt: list.generatedAt,
                  refreshing: list.refreshing,
                ),
              ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () =>
                  context.push(networkingNeedPath(summary.businessNeedId, tenantId: tenantId)),
              child: const Text('Xem bài và tất cả gợi ý'),
            ),
          ),
        ],
      ),
    );
  }
}
