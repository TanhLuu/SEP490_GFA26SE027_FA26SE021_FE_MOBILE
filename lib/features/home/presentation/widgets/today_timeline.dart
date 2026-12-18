import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';
import '../../domain/today_plan.dart';
import '../bloc/home_today_sources.dart';
import 'today_line_style.dart';
import 'today_source_tag.dart';

/// One dated line on a vertical rail: the time on the left, a dot in the kind's colour, then
/// the title, where it is from and its state. A running event or meeting is marked "Đang diễn
/// ra"; a line is dimmed only once it is over (its end passed, or its deadline for a vote).
class TodayTimelineRow extends StatelessWidget {
  const TodayTimelineRow({super.key, required this.item, required this.last, required this.timing});
  final TodayItem item;
  final bool last;
  final TodayTiming timing;

  @override
  Widget build(BuildContext context) {
    final style = todayLineStyle(item.kind);
    final ended = timing == TodayTiming.ended;
    final live = timing == TodayTiming.live;
    final flag = ended ? (item.endsAt == null ? 'đã qua' : 'đã kết thúc') : item.flag;
    final until = live ? item.endsAt : null;
    return Semantics(
      button: true,
      label:
          '${todayTime(item.at!)}${until == null ? '' : ' đến ${todayTime(until)}'}, '
          '${live ? 'đang diễn ra, ' : ''}${item.title}, ${item.detail}'
          '${flag == null ? '' : ', $flag'}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => openTodayItem(context, item),
        borderRadius: BorderRadius.circular(12),
        child: Opacity(
          opacity: ended ? .5 : 1,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 52,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          todayTime(item.at!),
                          style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w700),
                        ),
                        if (until != null)
                          Text('→ ${todayTime(until)}', style: AppTypography.caption),
                      ],
                    ),
                  ),
                ),
                _Rail(color: live ? AppColors.success : style.color, last: last),
                const SizedBox(width: 12),
                Expanded(
                  child: _Body(
                    item: item,
                    icon: style.icon,
                    color: style.color,
                    flag: flag,
                    live: live,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The dot of a line and the rail down to the next one.
class _Rail extends StatelessWidget {
  const _Rail({required this.color, required this.last});
  final Color color;
  final bool last;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 16,
    child: Column(
      children: [
        const SizedBox(height: 16),
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.scaffold, width: 2),
          ),
        ),
        Expanded(
          child: last ? const SizedBox() : VerticalDivider(width: 2, color: AppColors.border),
        ),
      ],
    ),
  );
}

class _Body extends StatelessWidget {
  const _Body({
    required this.item,
    required this.icon,
    required this.color,
    required this.flag,
    required this.live,
  });
  final TodayItem item;
  final IconData icon;
  final Color color;
  final String? flag;
  final bool live;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (item.source != null || live) ...[
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (live) const _LiveTag(),
              if (item.source != null) TodaySourceTag.of(item),
            ],
          ),
          const SizedBox(height: 5),
        ],
        Text(item.title, style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 3),
        Row(
          children: [
            Icon(icon, size: 15, color: AppColors.textSecondary),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                item.detail,
                style: AppTypography.caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (flag != null) ...[
              Text(' · ', style: AppTypography.caption),
              Text(
                flag!,
                style: AppTypography.caption.copyWith(color: color, fontWeight: FontWeight.w600),
              ),
            ],
          ],
        ),
      ],
    ),
  );
}

/// "Đang diễn ra": the event or meeting has started and not ended yet.
class _LiveTag extends StatelessWidget {
  const _LiveTag();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: AppColors.successSurface, borderRadius: AppRadius.pill),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: AppColors.success, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            'Đang diễn ra',
            style: AppTypography.caption.copyWith(
              color: AppColors.successText,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );
}
