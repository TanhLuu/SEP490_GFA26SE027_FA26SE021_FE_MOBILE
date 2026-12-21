import 'package:bizconnect_mobile/features/company/company_api.dart';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_models.dart';

import 'partner_suggestion_badge.dart';

/// A suggested partner in the sideways list: the ranking source,
/// the company, its industries, and the own post it was suggested for.
class DiscoveryPartnerCard extends StatelessWidget {
  const DiscoveryPartnerCard({
    super.key,
    required this.need,
    required this.item,
    required this.onTap,
  });
  final NeedRecommendationsSummary need;
  final RecommendedCompany item;
  final VoidCallback onTap;

  static const _terms = {
    'PRICE': 'giá',
    'QUANTITY': 'số lượng',
    'MIN_ORDER': 'đơn tối thiểu',
    'TIME': 'thời gian',
    'SPEC': 'quy cách',
    'LOCATION': 'khu vực',
  };

  /// Names the exact post selected, while keeping the strength of the claim clear.
  String get _reason => item.relatedPost != null
      ? item.isBasic
            ? 'Bài “${item.relatedPost!.title}” được xếp hạng theo từ khóa với bài “${need.title}”; cần xác nhận sản phẩm.'
            : 'Bài “${item.relatedPost!.title}” đã qua sàng lọc AI về sản phẩm so với bài “${need.title}”.'
      : 'Chưa có bài đối ứng hiện hành để giải thích gợi ý này.';

  /// The trade terms checked: met ones first, else unmet ones; missing data is not "unmet".
  /// Null when none were checked.
  String? get _termsLine {
    if (item.conditions.isEmpty) return null;
    List<String> named(String status) => [
      for (final c in item.conditions)
        if (c.status == status) _terms[c.code] ?? c.code,
    ];
    final met = named('MET'), unmet = named('NOT_MET');
    final total = item.conditions.length;
    if (met.isNotEmpty) {
      return 'Đáp ứng ${met.length}/$total điều kiện: ${met.join(', ')}';
    }
    if (unmet.isNotEmpty) return 'Chưa đáp ứng: ${unmet.join(', ')}';
    final all = [for (final c in item.conditions) _terms[c.code] ?? c.code];
    return 'Chưa so được ${all.join(', ')}';
  }

  @override
  Widget build(BuildContext context) {
    final company = item.company;
    final semantic = item.scoreKind == 'EMBEDDING_COSINE';
    final match = semantic
        ? 'Liên quan ${item.score.clamp(0, 1).toStringAsFixed(2).replaceAll('.', ',')}/1'
        : item.isBasic
        ? 'Xếp hạng theo từ khóa'
        : 'Khớp từ khóa';
    final terms = _termsLine;
    return SizedBox(
      width: 284,
      child: Material(
        color: AppColors.card,
        borderRadius: AppRadius.xl,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PartnerSuggestionBadge(item: item, match: match),
                const SizedBox(height: 10),
                _PartnerIdentity(company: company),
                const SizedBox(height: 10),
                // Why the AI suggested it: what was compared, then the trade terms it checked.
                Text(
                  _reason,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMedium.copyWith(fontSize: 14, height: 20 / 14),
                ),
                if (terms != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.checklist_rounded, size: 16, color: AppColors.textMuted),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          terms,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption,
                        ),
                      ),
                    ],
                  ),
                ],
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.isBasic ? 'Xem chi tiết gợi ý' : 'Xem đánh giá mức phù hợp',
                        style: AppTypography.bodySemiBold.copyWith(
                          fontSize: 14,
                          color: AppColors.link,
                        ),
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: AppColors.link),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PartnerIdentity extends StatelessWidget {
  const _PartnerIdentity({required this.company});

  final CompanyProfile company;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CompanyAvatar(companyId: company.companyId, name: company.displayName, size: 36),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            company.displayName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.titleSmall.copyWith(
              fontSize: 17,
              height: 22 / 17,
              letterSpacing: -.2,
            ),
          ),
        ),
      ],
    );
  }
}
