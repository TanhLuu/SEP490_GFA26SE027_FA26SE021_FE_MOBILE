import 'package:bizconnect_mobile/features/company/company_api.dart';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_models.dart';

import 'discovery_new_tag.dart';

/// A suggested partner as a short row: rank, company, ranking method and related post; tap for
/// details, ⋯ to hide it.
class DiscoveryPartnerRow extends StatelessWidget {
  const DiscoveryPartnerRow({
    super.key,
    required this.item,
    required this.last,
    required this.busy,
    required this.onDismiss,
    required this.onTap,
  });
  final RecommendedCompany item;
  final bool last;
  final bool busy;
  final VoidCallback onDismiss;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = item.scoreKind == 'EMBEDDING_COSINE';
    final facts = [
      semantic
          ? 'Liên quan ${item.score.clamp(0, 1).toStringAsFixed(2).replaceAll('.', ',')}/1'
          : item.isBasic
          ? 'Từ khóa · cần xác nhận sản phẩm'
          : 'Trùng từ khóa',
      if (item.relatedPost case final post?) 'bài “${post.title}”',
    ].join(' · ');
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: last
              ? null
              : Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            CompanyAvatar(
              companyId: item.company.companyId,
              name: item.company.displayName,
              size: 40,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('#${item.rank}', style: AppTypography.caption),
                      if (item.isNew) ...[
                        const SizedBox(width: 8),
                        const DiscoveryNewTag(),
                      ],
                    ],
                  ),
                  Text(
                    item.company.displayName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySemiBold.copyWith(fontSize: 16),
                  ),
                  Text(
                    facts,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption,
                  ),
                ],
              ),
            ),
            PopupMenuButton<int>(
              tooltip: 'Thao tác',
              icon: const Icon(Icons.more_horiz_rounded),
              enabled: !busy,
              onSelected: (_) => onDismiss(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 0,
                  child: Text(
                    'Ẩn ${item.company.displayName} cho bài này ở mọi hiệp hội',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
