import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../domain/today_plan.dart';
import '../bloc/home_today_sources.dart';
import 'today_line_style.dart';
import 'today_timeline.dart';

const _short = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
const _long = ['Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy', 'Chủ Nhật'];

String todayWeekday(DateTime at) => _long[at.weekday - 1];

/// "Tuần này": Monday to Sunday with a dot on days that have something, today selected; the
/// chosen day's lines below, or the next moment when the day is free.
class TodayWeek extends StatefulWidget {
  const TodayWeek({super.key, required this.plan});
  final TodayPlan plan;

  @override
  State<TodayWeek> createState() => _TodayWeekState();
}

class _TodayWeekState extends State<TodayWeek> {
  late DateTime _day = widget.plan.today;

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final items = plan.on(_day);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final day in plan.week)
              Expanded(
                child: _DayCell(
                  day: day,
                  selected: day == _day,
                  today: day == plan.today,
                  busy: plan.on(day).isNotEmpty,
                  onTap: () => setState(() => _day = day),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          '${_day == plan.today ? 'Hôm nay' : todayWeekday(_day)}, ${todayDate(_day)}',
          style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        if (items.isEmpty)
          _FreeDay(next: plan.nextAfter(_day))
        else
          for (final (index, item) in items.indexed)
            TodayTimelineRow(
              item: item,
              last: index == items.length - 1,
              past: item.at!.isBefore(plan.now),
            ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.selected,
    required this.today,
    required this.busy,
    required this.onTap,
  });
  final DateTime day;
  final bool selected, today, busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = selected
        ? (AppColors.isDark ? AppColors.onPrimary : AppColors.pickInk)
        : (today ? AppColors.primary : AppColors.textPrimary);
    return Semantics(
      button: true,
      selected: selected,
      label: '${todayWeekday(day)} ${todayDate(day)}${busy ? ', có lịch' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? (AppColors.isDark ? AppColors.primary : AppColors.pick)
                : AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? Colors.transparent : AppColors.cardBorder),
          ),
          child: Column(
            children: [
              Text(
                _short[day.weekday - 1],
                style: AppTypography.caption.copyWith(
                  color: selected && AppColors.isDark
                      ? AppColors.onBrandMuted
                      : (selected ? AppColors.pickInk : AppColors.textSecondary),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${day.day}',
                style: AppTypography.bodyLarge.copyWith(color: ink, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: busy
                      ? (selected && AppColors.isDark ? AppColors.onBrand : AppColors.primary)
                      : Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FreeDay extends StatelessWidget {
  const _FreeDay({required this.next});
  final TodayItem? next;

  @override
  Widget build(BuildContext context) {
    final next = this.next;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: next == null
          ? Text('Không có lịch.', style: AppTypography.bodyMedium)
          : InkWell(
              onTap: () => openTodayItem(context, next),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: 'Không có lịch · Tiếp theo ', style: AppTypography.bodyMedium),
                    TextSpan(
                      text:
                          '${todayWeekday(next.at!)} ${todayDate(next.at!)}, ${todayTime(next.at!)} · ${next.title}${next.source == null ? '' : ' (${next.source})'}',
                      style: AppTypography.bodyMedium.copyWith(color: AppColors.link),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
