import 'package:flutter/material.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart' show communityNoticePath;

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../domain/today_plan.dart';
import '../bloc/home_today_sources.dart';
import 'business_home_group.dart';
import 'today_line_style.dart';
import 'today_source_tag.dart';

/// "Thông báo từ hiệp hội": what association admins sent the company, from every association,
/// unread and important first, each tagged with its association.
class TodayNotices extends StatefulWidget {
  const TodayNotices({super.key, required this.notices, required this.onOpened});
  final List<TodayNotice> notices;

  /// Called when the owner comes back from a notice (it is now read).
  final VoidCallback onOpened;

  /// Notices shown before "Xem thêm".
  static const shown = 4;

  @override
  State<TodayNotices> createState() => _TodayNoticesState();
}

class _TodayNoticesState extends State<TodayNotices> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final notices = widget.notices;
    final visible = _all ? notices : notices.take(TodayNotices.shown).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BusinessHomeGroup(
          children: [
            for (final notice in visible)
              _NoticeRow(
                notice: notice,
                onTap: () async {
                  await openInAssociation(
                    context,
                    notice.tenantId,
                    communityNoticePath(notice.noticeId),
                  );
                  widget.onOpened();
                },
              ),
          ],
        ),
        if (!_all && notices.length > TodayNotices.shown)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => _all = true),
              child: Text('Xem thêm ${notices.length - TodayNotices.shown} thông báo'),
            ),
          ),
      ],
    );
  }
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow({required this.notice, required this.onTap});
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
