import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import 'package:bizconnect_mobile/features/membership/membership_api.dart';
import '../../../membership/domain/membership_repository.dart';

/// The owner's active memberships as premium cards: deep emerald with a fine gold edge, the
/// package, the association, the company and until when it holds. Several memberships swipe
/// sideways, with dots under them; a tap opens that membership.
class TodayMemberCards extends StatefulWidget {
  const TodayMemberCards({super.key, required this.memberships, this.onReturn});
  final List<MembershipRecord> memberships;

  /// Called after the opened membership closes, so the day can reload.
  final VoidCallback? onReturn;

  @override
  State<TodayMemberCards> createState() => _TodayMemberCardsState();
}

class _TodayMemberCardsState extends State<TodayMemberCards> {
  final _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cards = widget.memberships;
    if (cards.isEmpty) return const SizedBox.shrink();
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    final height = 196 * scale;
    return Column(
      children: [
        SizedBox(
          height: height,
          child: cards.length == 1
              ? _MemberCard(row: cards.single, onReturn: widget.onReturn)
              : PageView.builder(
                  controller: _pages,
                  itemCount: cards.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (_, i) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: _MemberCard(row: cards[i], onReturn: widget.onReturn),
                  ),
                ),
        ),
        if (cards.length > 1) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < cards.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _page ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == _page ? AppColors.primary : AppColors.borderStrong,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({required this.row, this.onReturn});
  final MembershipRecord row;
  final VoidCallback? onReturn;

  static String _date(String? iso) {
    final at = DateTime.tryParse(iso ?? '')?.toLocal();
    if (at == null) return '';
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(at.day)}/${two(at.month)}/${at.year}';
  }

  @override
  Widget build(BuildContext context) {
    final package = row.packageName.trim();
    final ends = _date(row.currentTermEndsAt);
    // A package already named "Hội viên …" is not prefixed again.
    final tier = package.isEmpty
        ? 'HỘI VIÊN'
        : package.toLowerCase().startsWith('hội viên')
        ? package.toUpperCase()
        : 'HỘI VIÊN · ${package.toUpperCase()}';
    final label = [
      'Thẻ hội viên ${row.tenantName}',
      if (package.isNotEmpty) package,
      if (ends.isNotEmpty) 'hiệu lực đến $ends',
    ].join(', ');
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: RadialGradient(
            center: const Alignment(1, -1),
            radius: 1.4,
            colors: AppColors.memberCardGradient,
            stops: const [0, .55, 1],
          ),
          boxShadow: AppColors.floatingShadow,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            splashColor: AppColors.onBrandHairline,
            onTap: () async {
              await context.push('$membershipsPath/detail/${row.membershipId}');
              onReturn?.call();
            },
            child: Container(
              margin: const EdgeInsets.all(10),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: AppColors.goldHairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          tier,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.eyebrow.copyWith(
                            fontSize: 11,
                            letterSpacing: 2,
                            color: AppColors.goldOnCard,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        width: 34,
                        height: 26,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFE3C98F), Color(0xFFB08D57)],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    row.tenantName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.titleLarge.copyWith(
                      fontSize: 21,
                      height: 26 / 21,
                      fontWeight: FontWeight.w500,
                      color: AppColors.creamOnCard,
                    ),
                  ),
                  const Spacer(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: _Fact(label: 'Doanh nghiệp', value: row.companyName),
                      ),
                      if (ends.isNotEmpty) ...[
                        const SizedBox(width: 12),
                        _Fact(label: 'Hiệu lực đến', value: ends, end: true),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value, this.end = false});
  final String label;
  final String value;
  final bool end;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: AppTypography.caption.copyWith(fontSize: 11.5, color: AppColors.creamOnCardMuted),
      ),
      const SizedBox(height: 2),
      Text(
        value.isEmpty ? '—' : value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.bodySemiBold.copyWith(
          fontSize: 14,
          color: AppColors.creamOnCard,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ],
  );
}
