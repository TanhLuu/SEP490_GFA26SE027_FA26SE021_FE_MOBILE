import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../community/presentation/community_routes.dart';
import '../../../networking/presentation/networking_paths.dart';
import '../../../payment/presentation/payment_routes.dart';
import '../../domain/today_plan.dart';
import 'today_line_style.dart';
import 'today_source_tag.dart';

/// The top of "Hôm nay": the date and a serif greeting with the page's buttons beside it, the
/// membership cards, four round shortcuts, then what waits as a statement: one line per thing
/// and the first thing's button, full width, under the list.
class TodayHero extends StatelessWidget {
  const TodayHero({
    super.key,
    required this.name,
    required this.actions,
    this.date,
    this.loading = false,
    this.trailing = const [],
    this.cards,
  });
  final String? name;
  final List<TodayItem> actions;

  /// Today's date line over the greeting ("THỨ BA, 22 THÁNG 12").
  final String? date;

  /// The day is still loading: the statement waits with a progress line.
  final bool loading;

  /// Buttons beside the greeting (appearance, notifications).
  final List<Widget> trailing;

  /// The membership cards, between the greeting and the shortcuts.
  final Widget? cards;

  @override
  Widget build(BuildContext context) {
    final name = this.name;
    final date = this.date;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (date != null) ...[
                    Text(date, style: AppTypography.eyebrow.copyWith(fontSize: 12.5)),
                    const SizedBox(height: 2),
                  ],
                  Semantics(
                    header: true,
                    child: Text(
                      name == null || name.isEmpty ? 'Xin chào' : 'Xin chào, $name',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.brandTitle.copyWith(fontSize: 23, height: 29 / 23),
                    ),
                  ),
                ],
              ),
            ),
            for (final button in trailing) ...[const SizedBox(width: 8), button],
          ],
        ),
        if (cards != null) ...[const SizedBox(height: 20), cards!],
        const SizedBox(height: 20),
        const _Shortcuts(),
        const SizedBox(height: 26),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text('Cần xử lý', style: AppTypography.sectionTitle.copyWith(fontSize: 19)),
              ),
            ),
            if (!loading)
              Text(
                actions.isEmpty ? 'Bạn đã xong việc hôm nay' : '${actions.length} việc cần làm',
                style: AppTypography.bodySemiBold.copyWith(
                  fontSize: 13.5,
                  color: AppColors.goldText,
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        if (loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: LinearProgressIndicator(),
          )
        else if (actions.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Không có khoản phí, lời mời hay hạn chót nào đang chờ.',
                    style: AppTypography.bodyMedium,
                  ),
                ),
              ],
            ),
          )
        else ...[
          for (var i = 0; i < actions.length; i++) _StatementLine(item: actions[i], first: i == 0),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              textStyle: AppTypography.button.copyWith(fontSize: 15.5),
            ),
            onPressed: () => openTodayItem(context, actions.first),
            child: Text(todayAction(actions.first.kind)),
          ),
        ],
      ],
    );
  }
}

/// The four places an owner reaches most from "Hôm nay": round buttons with a fine gold ring.
class _Shortcuts extends StatelessWidget {
  const _Shortcuts();

  static const _items = [
    (label: 'Hội phí', icon: Icons.receipt_long_outlined, path: paymentsPath),
    (label: 'Sự kiện', icon: Icons.event_outlined, path: communityEventsPath),
    (label: 'Biểu quyết', icon: Icons.how_to_vote_outlined, path: communityVotingPath),
    (label: 'Kết nối', icon: Icons.handshake_outlined, path: networkingConnectionsPath),
  ];

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final item in _items)
        Expanded(
          child: Semantics(
            button: true,
            label: item.label,
            excludeSemantics: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () =>
                  item.path == paymentsPath ? context.push(item.path) : context.go(item.path),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.goldRing),
                      ),
                      child: Icon(item.icon, color: AppColors.primary, size: 23),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textStrong,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

/// One waiting thing as a statement line: a round tinted icon, where it comes from, what it is,
/// and on the right what to do. The first line's button is the big one under the list.
class _StatementLine extends StatelessWidget {
  const _StatementLine({required this.item, required this.first});
  final TodayItem item;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final style = todayLineStyle(item.kind);
    return InkWell(
      onTap: () => openTodayItem(context, item),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: first ? null : Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: style.color.withValues(alpha: AppColors.isDark ? .22 : .13),
                shape: BoxShape.circle,
              ),
              child: Icon(style.icon, color: style.color, size: 21),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (item.source != null) ...[TodaySourceTag.of(item), const SizedBox(height: 6)],
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySemiBold.copyWith(fontSize: 15.5),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.detail,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(fontSize: 13.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (first)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 128),
                child: TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    foregroundColor: AppColors.link,
                    textStyle: AppTypography.bodySemiBold.copyWith(fontSize: 13.5),
                  ),
                  onPressed: () => openTodayItem(context, item),
                  child: Text(todayAction(item.kind), textAlign: TextAlign.right),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The button of an action on "Hôm nay".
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
