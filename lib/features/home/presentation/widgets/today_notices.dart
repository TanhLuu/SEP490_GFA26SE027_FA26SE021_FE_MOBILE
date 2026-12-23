import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart' show communityNoticePath;

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../app/widgets/business_route_paths.dart';
import '../../domain/today_plan.dart';
import '../bloc/home_today_sources.dart';
import 'business_home_group.dart';
import 'today_line_style.dart';
import 'today_source_tag.dart';

/// "Thông báo từ hiệp hội" on "Hôm nay": at most [shown] unread notices from every association
/// (important first), each tagged with its association, or one quiet line when all are read; the
/// full list is on its own page.
class TodayNotices extends StatelessWidget {
  const TodayNotices({super.key, required this.notices, this.incomplete = false});
  final List<TodayNotice> notices;

  /// Some association's notices could not be read.
  final bool incomplete;

  /// Unread notices shown on "Hôm nay".
  static const shown = 3;

  @override
  Widget build(BuildContext context) {
    final unread = notices.where((n) => n.unread).take(shown).toList();
    return BusinessHomeGroup(
      children: [
        if (unread.isEmpty && incomplete)
          ListTile(
            leading: Icon(Icons.cloud_off_outlined, color: AppColors.textSecondary),
            title: Text('Chưa tải được hết thông báo', style: AppTypography.bodyLarge),
            subtitle: Text('Kéo xuống để tải lại', style: AppTypography.caption),
          )
        else if (unread.isEmpty)
          ListTile(
            leading: Icon(Icons.mark_email_read_outlined, color: AppColors.success),
            title: Text(
              notices.isEmpty ? 'Hiệp hội chưa gửi thông báo nào' : 'Bạn đã đọc hết thông báo',
              style: AppTypography.bodyLarge,
            ),
            subtitle: notices.isEmpty
                ? null
                : Text('Xem lại các thông báo trước', style: AppTypography.caption),
            trailing: Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
            onTap: () => context.push(BusinessRoutePaths.homeNotices),
          )
        else
          for (final notice in unread)
            TodayNoticeRow(
              notice: notice,
              onTap: () =>
                  openInAssociation(context, notice.tenantId, communityNoticePath(notice.noticeId)),
            ),
      ],
    );
  }
}

class TodayNoticeRow extends StatelessWidget {
  const TodayNoticeRow({super.key, required this.notice, required this.onTap});
  final TodayNotice notice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: [
        notice.source,
        notice.title,
        if (notice.important) 'quan trọng',
        if (notice.unread) 'chưa đọc',
      ].join(', '),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: notice.unread ? AppColors.primary : Colors.transparent,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TodaySourceTag(source: notice.source, tenantId: notice.tenantId),
                    const SizedBox(height: 5),
                    Text(
                      notice.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyLarge.copyWith(
                        fontWeight: notice.unread ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text.rich(
                      TextSpan(
                        children: [
                          if (notice.important)
                            TextSpan(
                              text: 'Quan trọng · ',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.warning,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          TextSpan(
                            text: '${todayDate(notice.at)} ${todayTime(notice.at)}',
                            style: AppTypography.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
