import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../domain/today_plan.dart';
import 'today_line_style.dart';
import 'today_source_tag.dart';

/// The brand card at the top of "Hôm nay": the greeting, how many things wait, and the most
/// urgent one with its button; swiping shows the next. With nothing waiting it says so.
class TodayHero extends StatefulWidget {
  const TodayHero({super.key, required this.name, required this.actions});
  final String? name;
  final List<TodayItem> actions;

  @override
  State<TodayHero> createState() => _TodayHeroState();
}

class _TodayHeroState extends State<TodayHero> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final actions = widget.actions;
    final name = widget.name;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDeep],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name == null || name.isEmpty ? 'Xin chào' : 'Xin chào, $name',
              style: AppTypography.bodyMedium.copyWith(color: AppColors.onBrandMuted),
            ),
            const SizedBox(height: 4),
            Text(
              actions.isEmpty ? 'Bạn đã xong việc hôm nay' : '${actions.length} việc cần làm',
              style: AppTypography.titleLarge.copyWith(
                color: AppColors.onBrand,
                fontSize: 26,
                fontWeight: FontWeight.w700,
                letterSpacing: -.4,
              ),
            ),
            const SizedBox(height: 14),
            if (actions.isEmpty)
              Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: AppColors.onBrandSuccess, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Không có khoản phí, lời mời hay hạn chót nào đang chờ.',
                      style: AppTypography.bodyMedium.copyWith(color: AppColors.onBrandMuted),
                    ),
                  ),
                ],
              )
            else ...[
              SizedBox(
                height: 146,
                child: PageView.builder(
                  itemCount: actions.length,
                  onPageChanged: (page) => setState(() => _page = page),
                  itemBuilder: (context, index) => _Action(item: actions[index]),
                ),
              ),
              if (actions.length > 1) ...[
                const SizedBox(height: 10),
                _Dots(count: actions.length, page: _page),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.item});
  final TodayItem item;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (item.source != null) ...[
        TodaySourceTag.of(item, onBrand: true),
        const SizedBox(height: 8),
      ],
      Text(
        item.title,
        style: AppTypography.bodyLarge.copyWith(
          color: AppColors.onBrand,
          fontWeight: FontWeight.w600,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      const SizedBox(height: 2),
      Text(
        item.detail,
        style: AppTypography.caption.copyWith(color: AppColors.onBrandMuted),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      const Spacer(),
      SizedBox(
        width: double.infinity,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.onBrand,
            foregroundColor: AppColors.primaryDeep,
          ),
          onPressed: () => openTodayItem(context, item),
          child: Text(todayAction(item.kind)),
        ),
      ),
    ],
  );
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.page});
  final int count, page;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var i = 0; i < count; i++)
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: i == page ? 18 : 6,
          height: 6,
          decoration: BoxDecoration(
            color: i == page ? AppColors.onBrand : AppColors.onBrandFill,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
    ],
  );
}

/// The button of an action on the hero card.
String todayAction(TodayKind kind) => switch (kind) {
  TodayKind.fee => 'Thanh toán hội phí',
  TodayKind.plan => 'Chọn gói và thanh toán',
  TodayKind.term => 'Gia hạn hội viên',
  TodayKind.post => 'Gia hạn bài đăng',
  TodayKind.connection => 'Xem yêu cầu kết nối',
  TodayKind.application => 'Hoàn tất yêu cầu',
  TodayKind.invitation => 'Xem lời mời',
  TodayKind.vote => 'Bỏ phiếu ngay',
  TodayKind.survey => 'Trả lời khảo sát',
  TodayKind.meeting => 'Xem lịch hẹn',
  TodayKind.event => 'Xem sự kiện',
};
