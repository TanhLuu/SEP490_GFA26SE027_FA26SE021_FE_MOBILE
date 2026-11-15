import '../../domain/membership_record.dart';
import 'package:flutter/material.dart';

import 'open_member_detail.dart';
import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/record_widgets.dart';

import '../pages/membership_page_helpers.dart';

/// A join request as a row: the association, the review status in its color, and whether it
/// came from an invitation.
class MembershipRequestRow extends StatelessWidget {
  const MembershipRequestRow({super.key, required this.item});
  final MembershipRecord item;

  @override
  Widget build(BuildContext context) {
    final status = item.status;
    return InkWell(
      onTap: () => openMemberDetail(context, '/memberships/applications/${item.applicationId}'),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.tenantName,
                      style: AppTypography.bodyLarge.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: membershipApplicationStatuses[status] ?? status,
                            style: TextStyle(
                              color: StatusBadge.colorOf(statusToneOf(status)),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          TextSpan(
                            text: item.invitationId.isEmpty
                                ? ' · Tự đăng ký'
                                : ' · Từ lời mời của hiệp hội',
                          ),
                        ],
                      ),
                      style: AppTypography.bodyMedium.copyWith(fontSize: 14),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: AppColors.textPlaceholder),
            ],
          ),
        ),
      ),
    );
  }
}
