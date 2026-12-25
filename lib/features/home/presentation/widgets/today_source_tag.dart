import 'package:flutter/material.dart';

import 'package:bizconnect_mobile/features/membership/membership_api.dart'
    show AssociationTint, associationTagColors;

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../domain/today_plan.dart';
import '../bloc/home_today_sources.dart';

/// Where a line comes from: the association's name in its own colour, or "Thị trường" for the
/// trade network. "Hôm nay" mixes every association, so each line says which one it belongs to.
class TodaySourceTag extends StatelessWidget {
  const TodaySourceTag({super.key, required this.source, this.tenantId, this.onBrand = false});

  /// The tag of a timeline line.
  TodaySourceTag.of(TodayItem item, {Key? key, bool onBrand = false})
    : this(key: key, source: item.source, tenantId: item.tintTenantId, onBrand: onBrand);

  final String? source;

  /// The association whose colour tints the tag; none for the trade network.
  final String? tenantId;

  /// On the green hero card: a light tag instead of a tinted one.
  final bool onBrand;

  @override
  Widget build(BuildContext context) {
    final source = this.source;
    if (source == null) return const SizedBox.shrink();
    final tenant = tenantId;
    if (onBrand) {
      return _Tag(
        label: source,
        icon: _icon(source, tenant),
        color: AppColors.onBrand,
        fill: AppColors.onBrandFill,
      );
    }
    if (tenant == null) {
      return _Tag(
        label: source,
        icon: _icon(source, tenant),
        color: AppColors.primary,
        fill: AppColors.primarySubtle,
      );
    }
    return AssociationTint(
      tenantId: tenant,
      builder: (context, color) {
        final (:text, :fill) = associationTagColors(color);
        return _Tag(label: source, icon: Icons.groups_rounded, color: text, fill: fill);
      },
    );
  }

  static IconData _icon(String source, String? tenant) => tenant != null
      ? Icons.groups_rounded
      : (source == TodaySources.market ? Icons.swap_horiz_rounded : Icons.group_add_outlined);
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.icon, required this.color, required this.fill});
  final String label;
  final IconData icon;
  final Color color, fill;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(999)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}
