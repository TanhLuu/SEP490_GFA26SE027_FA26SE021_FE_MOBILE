import 'association_tint.dart';
import '../pages/association_info_page.dart';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

class MembershipDirectoryRowPanel extends StatelessWidget {
  const MembershipDirectoryRowPanel({
    super.key,
    required this.last,
    required this.selected,
    required this.tenantId,
    required this.name,
    required this.short,
    required this.enabled,
    required this.standing,
    required this.verified,
  });

  final bool last;
  final bool selected;
  final String tenantId;
  final String name;
  final String short;
  final bool enabled;
  final String? standing;
  final bool verified;

  @override
  Widget build(BuildContext context) {
    final last = this.last;
    final selected = this.selected;
    final tenantId = this.tenantId;
    final name = this.name;
    final short = this.short;
    final enabled = this.enabled;
    final standing = this.standing;
    final verified = this.verified;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: last || selected ? null : Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: selected ? 12 : 0, vertical: 12),
        child: Row(
          children: [
            AssociationMark(tenantId: tenantId, name: name, shortName: short),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: AppTypography.bodyLarge.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: enabled || selected ? AppColors.textPrimary : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text.rich(
                    TextSpan(
                      children: [
                        if (standing != null)
                          TextSpan(text: standing)
                        else if (short.isNotEmpty)
                          TextSpan(text: short),
                        if (verified) ...[
                          if (standing != null || short.isNotEmpty) const TextSpan(text: ' · '),
                          TextSpan(
                            text: 'Đã xác minh',
                            style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ],
                    ),
                    style: AppTypography.bodyMedium.copyWith(fontSize: 14),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Thông tin hiệp hội',
              icon: Icon(Icons.info_outline_rounded, color: AppColors.textSecondary),
              onPressed: () => showAssociationInfo(context, tenantId: tenantId, name: name),
            ),
            if (selected)
              Icon(Icons.check_circle_rounded, color: AppColors.textPrimary)
            else if (enabled)
              Icon(Icons.chevron_right_rounded, color: AppColors.textPlaceholder),
          ],
        ),
      ),
    );
  }
}
