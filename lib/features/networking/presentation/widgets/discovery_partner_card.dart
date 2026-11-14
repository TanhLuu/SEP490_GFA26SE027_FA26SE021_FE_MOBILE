import 'package:bizconnect_mobile/features/company/company_api.dart';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_models.dart';

import 'discovery_partner_card_actions.dart';

/// A partner the AI suggests, as a card in the sideways list: the suggestion mark (new or not),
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
  };

  /// What the AI compared: the partner's matching post (or its profile) against the user's post.
  String get _reason => item.relatedPost != null
      ? 'Bài “${item.relatedPost!.title}” của họ khớp với bài “${need.title}” của bạn.'
      : 'Ngành nghề và mô tả của họ khớp với bài “${need.title}” của bạn.';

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
    if (met.isNotEmpty) return 'Đáp ứng ${met.length}/$total điều kiện: ${met.join(', ')}';
    if (unmet.isNotEmpty) return 'Chưa đáp ứng: ${unmet.join(', ')}';
    final all = [for (final c in item.conditions) _terms[c.code] ?? c.code];
    return 'Chưa đủ thông tin để so sánh ${all.join(', ')}';
  }

  @override
  Widget build(BuildContext context) {
    final company = item.company;
    final semantic = item.scoreKind == 'EMBEDDING_COSINE';
    final match = semantic
        ? 'Liên quan ${item.score.clamp(0, 1).toStringAsFixed(2).replaceAll('.', ',')}/1'
        : 'Trùng từ khóa';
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
                DiscoveryPartnerCardActions(item: item, match: match),
                const SizedBox(height: 10),
                _DiscoveryPartnerCardActions(company: company),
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
                        'Xem đánh giá của AI',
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

class _DiscoveryPartnerCardActions extends StatelessWidget {
  const _DiscoveryPartnerCardActions({required this.company});

  final CompanyProfile company;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final company = this.company;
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
