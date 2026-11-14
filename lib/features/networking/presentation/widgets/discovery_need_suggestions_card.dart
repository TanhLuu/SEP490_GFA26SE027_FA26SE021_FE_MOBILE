import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_models.dart';

import '../networking_paths.dart';

import 'discovery_need_suggestions_card_actions.dart';
import 'discovery_need_suggestions_card_content.dart';

/// One own post with its top AI suggestions (design D): the post, how many partners are new, the
/// partners as compact rows, and the way to every suggestion of the post.
class DiscoveryNeedSuggestionsCard extends StatelessWidget {
  const DiscoveryNeedSuggestionsCard({super.key, required this.summary});
  final NeedRecommendationsSummary summary;

  @override
  Widget build(BuildContext context) {
    final list = summary.recommendations;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: AppColors.card,
        borderRadius: AppRadius.xl,
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DiscoveryNeedSuggestionsCardActions(summary: summary),
              const SizedBox(height: 6),
              Text(
                summary.title,
                style: AppTypography.bodyLarge.copyWith(fontSize: 17, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              if (list.pending)
                Text('AI đang chuẩn bị gợi ý cho bài đăng này.', style: AppTypography.bodyMedium)
              else if (list.items.isEmpty)
                Text(
                  'Chưa tìm thấy doanh nghiệp phù hợp. Thử bổ sung từ khóa về sản phẩm, dịch vụ '
                  'hoặc ngành nghề trong mô tả.',
                  style: AppTypography.bodyMedium,
                )
              else
                for (final item in list.items) DiscoveryNeedSuggestionsCardContent(item: item),
              const Divider(height: 16),
              InkWell(
                onTap: () => context.push(networkingNeedPath(summary.businessNeedId)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Xem chi tiết gợi ý và lý do',
                          style: AppTypography.bodySemiBold.copyWith(color: AppColors.link),
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: AppColors.link),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
