import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_models.dart';

import '../pages/discovery_pages_helpers.dart';
import 'business_trade_details.dart';
import 'discovery_new_tag.dart';
import 'trade_condition_list.dart';

/// One B2B post, the same card everywhere: buying or selling, the title, price and quantity, who
/// posted it and, for a suggestion, which own post it answers and the trade terms it meets.
class MarketPostCard extends StatelessWidget {
  MarketPostCard.need(BusinessNeed need, {super.key, required this.onTap, this.own = false})
    : title = need.title,
      needType = need.needType,
      companyName = need.companyName,
      terms = tradeTerms(need.trade, need.unitName),
      note = [
        ?need.productCategory?.label,
        if (need.expiresAt case final expires?)
          'hạn ${expires.day}/${expires.month}/${expires.year}',
      ].join(' · '),
      fits = null,
      conditions = null,
      byKeyword = false,
      isNew = false,
      trailing = null;

  MarketPostCard.recommended(RecommendedPost post, {super.key, required this.onTap})
    : title = post.title,
      needType = post.needType,
      companyName = post.companyName,
      terms = post.trade == null ? null : tradeTerms(post.trade!, post.unitName),
      note = post.productCategory?.label ?? '',
      fits = post.matchedPostTitle == null ? null : 'Hợp với bài “${post.matchedPostTitle}”',
      conditions = null,
      byKeyword = false,
      isNew = false,
      own = false,
      trailing = null;

  /// [forPost] names the own post when the list mixes suggestions of several posts.
  MarketPostCard.suggestion(
    RecommendedCompany item, {
    super.key,
    required this.onTap,
    String? forPost,
    this.trailing,
  }) : title = item.relatedPost?.title ?? item.company.displayName,
       needType = item.relatedPost?.needType,
       companyName = item.relatedPost == null ? null : item.company.displayName,
       terms = item.relatedPost?.trade == null
           ? null
           : tradeTerms(item.relatedPost!.trade!, item.relatedPost!.unitName),
       note = '',
       fits = forPost == null ? null : '${item.isBasic ? 'Có thể hợp' : 'Hợp'} với bài “$forPost”',
       conditions = tradeConditionSummary(item.conditions),
       byKeyword = item.isBasic,
       isNew = item.isNew,
       own = false;

  final String title, note;
  final String? needType, companyName, terms, fits, conditions;
  final bool byKeyword, isNew, own;
  final Widget? trailing;
  final VoidCallback onTap;

  Widget _line(IconData icon, String text, Color color) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(color: color),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: AppColors.card,
      borderRadius: AppRadius.lg,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (needType case final type?) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        type == 'BUY' ? 'MUA' : 'BÁN',
                        style: AppTypography.eyebrow.copyWith(
                          fontWeight: FontWeight.w700,
                          color: discoveryKindColor(type),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyLarge.copyWith(
                        fontSize: 16,
                        height: 22 / 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (isNew) ...[const SizedBox(width: 8), const DiscoveryNewTag()],
                  ?trailing,
                ],
              ),
              if (terms case final terms?)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    terms,
                    style: AppTypography.bodySemiBold.copyWith(
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              if (own || companyName != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    own ? 'Bài của bạn' : companyName!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: 14,
                      color: own ? AppColors.link : null,
                      fontWeight: own ? FontWeight.w600 : null,
                    ),
                  ),
                ),
              if (note.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(note, style: AppTypography.caption),
                ),
              if (fits case final fits?)
                _line(Icons.check_rounded, fits, byKeyword ? AppColors.textMuted : AppColors.link),
              if (conditions case final conditions?)
                _line(Icons.checklist_rounded, conditions, AppColors.textSecondary),
              if (byKeyword)
                _line(
                  Icons.info_outline_rounded,
                  'Tìm theo từ khóa, bạn nên hỏi lại',
                  AppColors.warningText,
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
