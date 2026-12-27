import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/brand_surface.dart';
import '../../domain/today_plan.dart';
import '../bloc/home_today_sources.dart' show todayDate, todayTime;
import 'today_line_style.dart';
import 'today_source_tag.dart';

/// The brand card at the top of "Hôm nay": the greeting, how many things wait, and the most
/// urgent one with its button; swiping shows the next. With nothing waiting it says so, unless
/// part of the day could not be read ([incomplete]).
class TodayHero extends StatefulWidget {
  const TodayHero({
    super.key,
    required this.name,
    required this.actions,
    this.incomplete = false,
    this.onReload,
  });
  final String? name;
  final List<TodayItem> actions;
  final bool incomplete;
  final VoidCallback? onReload;

  @override
  State<TodayHero> createState() => _TodayHeroState();
}

class _TodayHeroState extends State<TodayHero> {
  int _page = 0;

  /// The pages share one height: a second title line when any action needs it.
  double _extraTitleHeight(BuildContext context, double width) {
    final scaler = MediaQuery.textScalerOf(context);
    final wraps = widget.actions.any((action) {
      final painter = TextPainter(
        text: TextSpan(text: action.title, style: _actionTitleStyle),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        maxLines: 1,
      )..layout(maxWidth: width);
      final exceeds = painter.didExceedMaxLines;
      painter.dispose();
      return exceeds;
    });
    return wraps ? scaler.scale(_actionTitleStyle.fontSize!) * _actionTitleStyle.height! : 0;
  }

  @override
  Widget build(BuildContext context) {
    final actions = widget.actions;
    final name = widget.name;
    final unknown = actions.isEmpty && widget.incomplete;
    // The title, detail and button of an action grow with the reader's text size.
    final actionHeight = 146 + (MediaQuery.textScalerOf(context).scale(100) - 100).clamp(0, 200);
    return BrandSurface(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      child: LayoutBuilder(
        builder: (context, box) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name == null || name.isEmpty ? 'Xin chào' : 'Xin chào, $name',
              style: AppTypography.bodyMedium.copyWith(color: AppColors.onBrandMuted),
            ),
            const SizedBox(height: 4),
            Text(
              unknown
                  ? 'Chưa tải được hết việc hôm nay'
                  : actions.isEmpty
                  ? 'Bạn đã xong việc hôm nay'
                  : '${actions.length} việc cần làm',
              style: AppTypography.titleLarge.copyWith(
                color: AppColors.onBrand,
                fontSize: 26,
                fontWeight: FontWeight.w700,
                letterSpacing: -.4,
              ),
            ),
            const SizedBox(height: 14),
            if (unknown) ...[
              Text(
                'Có thể còn việc đang chờ bạn.',
                style: AppTypography.bodyMedium.copyWith(color: AppColors.onBrandMuted),
              ),
              const SizedBox(height: 14),
              _HeroButton(label: 'Tải lại', onPressed: widget.onReload),
            ] else if (actions.isEmpty)
              Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: AppColors.onBrandSuccess, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Không có khoản phí, lời mời hay hạn chót nào trong ${TodayPlan.deadlineDays} ngày tới.',
                      style: AppTypography.bodyMedium.copyWith(color: AppColors.onBrandMuted),
                    ),
                  ),
                ],
              )
            else ...[
              SizedBox(
                height: actionHeight + _extraTitleHeight(context, box.maxWidth),
                child: PageView.builder(
                  itemCount: actions.length,
                  onPageChanged: (page) => setState(() => _page = page),
                  itemBuilder: (context, index) => _Action(item: actions[index]),
                ),
              ),
              if (actions.length > 1) ...[
                const SizedBox(height: 10),
                _Dots(count: actions.length, page: _page.clamp(0, actions.length - 1)),
              ],
              if (widget.incomplete) ...[
                const SizedBox(height: 10),
                Text(
                  'Một số mục chưa tải được, có thể còn việc khác. Kéo xuống để tải lại.',
                  style: AppTypography.caption.copyWith(color: AppColors.onBrandMuted),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

TextStyle get _actionTitleStyle =>
    AppTypography.bodyLarge.copyWith(color: AppColors.onBrand, fontWeight: FontWeight.w600);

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
      Text(item.title, style: _actionTitleStyle, maxLines: 2, overflow: TextOverflow.ellipsis),
      const SizedBox(height: 2),
      Text(
        item.at == null
            ? item.detail
            : '${todayTime(item.at!)} ngày ${todayDate(item.at!)} · ${item.detail}',
        style: AppTypography.caption.copyWith(color: AppColors.onBrandMuted),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      const Spacer(),
      _HeroButton(label: todayAction(item.kind), onPressed: () => openTodayItem(context, item)),
    ],
  );
}

class _HeroButton extends StatelessWidget {
  const _HeroButton({required this.label, required this.onPressed});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.onBrand,
        foregroundColor: AppColors.brandCardGradient.last,
      ),
      onPressed: onPressed,
      // Stays on one line with large text: the card's height is fixed.
      child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
    ),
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
  TodayKind.meeting => 'Trả lời lịch hẹn',
  TodayKind.event => 'Xem sự kiện',
  TodayKind.documents => 'Nộp giấy tờ',
  TodayKind.suspension => 'Xem lý do tạm ngưng',
};
