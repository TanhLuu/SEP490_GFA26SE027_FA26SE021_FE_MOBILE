import '../../domain/membership_record.dart';
import 'association_tint.dart';

import '../membership_presentation.dart';
import 'package:flutter/material.dart';
import 'open_member_detail.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';

/// One membership as a compact row: the association's mark, name and standing; it opens the
/// association's space when active, otherwise the membership.
class MembershipAssociationRow extends StatelessWidget {
  const MembershipAssociationRow({super.key, required this.row, required this.last});
  final MembershipRecord row;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final status = row.status;
    final name = row.tenantName;
    final tenantId = row.tenantId;
    final detail = '/memberships/detail/${row.membershipId}';
    final ends = DateTime.tryParse((row.currentTermEndsAt ?? ''));
    final days = ends?.difference(DateTime.now()).inDays;
    final active = status == 'ACTIVE';
    final soon = active && days != null && days <= 30;
    final scope = context.read<CommunityScopeBloc>();
    final inSpace = active && scope.state.associations.any((a) => a.tenantId == tenantId);
    final line = active
        ? [
            if (row.packageName.isNotEmpty) row.packageName,
            if (days != null) soon ? 'hết hạn sau ${days < 0 ? 0 : days} ngày' : 'còn $days ngày',
          ].join(' · ')
        : membershipNextSteps[status] ?? membershipStatusLabels[status] ?? status;
    return InkWell(
      onTap: () {
        if (inSpace) {
          scope.add(CommunityScopeSelectRequested(tenantId));
          context.go(communityPath);
        } else {
          openMemberDetail(context, detail);
        }
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: last ? null : Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              AssociationMark(tenantId: tenantId, name: name),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyLarge.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      line,
                      style: AppTypography.bodyMedium.copyWith(
                        fontSize: 14,
                        color: !active || soon ? AppColors.warningText : null,
                        fontWeight: !active || soon ? FontWeight.w600 : null,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Gói & hội phí',
                icon: Icon(Icons.receipt_long_outlined, color: AppColors.textSecondary),
                onPressed: () => openMemberDetail(context, detail),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
