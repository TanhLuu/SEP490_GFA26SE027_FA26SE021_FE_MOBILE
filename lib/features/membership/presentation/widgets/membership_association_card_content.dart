import 'association_tint.dart';

import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_typography.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';

import 'membership_card_pill.dart';

class MembershipAssociationCardContent extends StatelessWidget {
  const MembershipAssociationCardContent({
    super.key,
    required this.inSpace,
    required this.detail,
    required this.package,
    required this.soft,
    required this.tenantId,
    required this.name,
    required this.term,
    required this.soon,
    required this.openSpace,
  });

  final bool inSpace;
  final String detail;
  final String package;
  final Color soft;
  final String tenantId;
  final String name;
  final String term;
  final bool soon;

  final void Function(String) openSpace;

  @override
  Widget build(BuildContext context) {
    final inSpace = this.inSpace;
    final detail = this.detail;
    final package = this.package;
    final soft = this.soft;
    final tenantId = this.tenantId;
    final name = this.name;
    final term = this.term;
    final soon = this.soon;
    final openSpace = this.openSpace;
    return InkWell(
      onTap: inSpace ? () => openSpace(communityPath) : () => context.push(detail),
      splashColor: const Color(0x1FFFFFFF),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 14, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    package.isEmpty ? 'Chưa chọn gói' : package,
                    style: AppTypography.caption.copyWith(color: soft),
                  ),
                ),
                const SizedBox(width: 8),
                MembershipCardPill(label: 'Gói & hội phí', onTap: () => context.push(detail)),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                AssociationMark(tenantId: tenantId, name: name, size: 42, onColor: true),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    name.isEmpty ? 'Hiệp hội' : name,
                    style: AppTypography.titleLarge.copyWith(
                      fontSize: 22,
                      height: 27 / 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.4,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              term,
              style: AppTypography.bodyMedium.copyWith(
                fontSize: 14,
                color: soon ? const Color(0xFFFCD58A) : const Color(0xC7FFFFFF),
                fontWeight: soon ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
