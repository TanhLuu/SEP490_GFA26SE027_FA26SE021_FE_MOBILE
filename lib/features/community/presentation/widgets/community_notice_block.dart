import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/community_models.dart';

import 'community_widgets.dart';

/// A notice as a filled block: title, then kind, importance and time; unread ones carry a dot.
class CommunityNoticeBlock extends StatelessWidget {
  const CommunityNoticeBlock({super.key, required this.notice, required this.onTap});
  final MemberNotice notice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.card,
    borderRadius: const BorderRadius.all(Radius.circular(16)),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(Icons.campaign_outlined, size: 20, color: AppColors.textPrimary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notice.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySemiBold.copyWith(
                      fontWeight: notice.readAt == null ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      'Thông báo từ hiệp hội',
                      if (notice.important) 'Quan trọng',
                      when(notice.deliveredAt),
                    ].join(' · '),
                    style: AppTypography.caption,
                  ),
                ],
              ),
            ),
            if (notice.readAt == null)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 8),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: AppColors.success, shape: BoxShape.circle),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
