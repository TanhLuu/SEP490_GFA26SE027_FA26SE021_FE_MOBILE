import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../domain/today_plan.dart';
import '../bloc/home_today_sources.dart';
import 'today_line_style.dart';
import 'today_source_tag.dart';

/// One dated line on a vertical rail: the time on the left, a dot in the kind's colour, then
/// the title, where it is from and its state.
class TodayTimelineRow extends StatelessWidget {
  const TodayTimelineRow({super.key, required this.item, required this.last, required this.past});
  final TodayItem item;
  final bool last, past;

  @override
  Widget build(BuildContext context) {
    final style = todayLineStyle(item.kind);
    final flag = past ? 'đã qua' : item.flag;
    return Semantics(
      button: true,
      label:
          '${todayTime(item.at!)}, ${item.title}, ${item.detail}${flag == null ? '' : ', $flag'}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => openTodayItem(context, item),
        borderRadius: BorderRadius.circular(12),
        child: Opacity(
          opacity: past ? .5 : 1,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 52,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      todayTime(item.at!),
                      style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                _Rail(color: style.color, last: last),
                const SizedBox(width: 12),
                Expanded(
                  child: _Body(item: item, icon: style.icon, color: style.color, flag: flag),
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
  const _Body({required this.item, required this.icon, required this.color, required this.flag});
  final TodayItem item;
  final IconData icon;
  final Color color;
  final String? flag;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (item.source != null) ...[TodaySourceTag.of(item), const SizedBox(height: 5)],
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
