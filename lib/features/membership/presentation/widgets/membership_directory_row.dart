import '../../domain/association_summary.dart';
import '../membership_presentation.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import 'membership_directory_row_panel.dart';

/// An association in the directory: its color, name, short name or standing with the company,
/// the legal check, and its introduction one tap away.
class MembershipDirectoryRow extends StatelessWidget {
  const MembershipDirectoryRow({
    super.key,
    required this.association,
    required this.selected,
    required this.enabled,
    required this.last,
    required this.onTap,
  });
  final AssociationSummary association;
  final bool selected;
  final bool enabled;
  final bool last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tenantId = association.tenantId;
    final name = association.displayName;
    final relationship = association.relationship;
    final standing = relationship == null
        ? null
        : relationship.membershipId != null
        ? (membershipStatusLabels[relationship.membershipStatus] ?? 'Đã tham gia')
        : relationship.applicationStatus == 'DRAFT'
        ? 'Có yêu cầu chưa gửi'
        : 'Đang chờ hiệp hội duyệt';
    final verified = association.legalVerifiedAt.isNotEmpty;
    final short = association.shortName;
    return Material(
      color: selected ? AppColors.card : Colors.transparent,
      borderRadius: const BorderRadius.all(Radius.circular(16)),
      child: InkWell(
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        onTap: enabled ? onTap : null,
        child: MembershipDirectoryRowPanel(
          last: last,
          selected: selected,
          tenantId: tenantId,
          name: name,
          short: short,
          enabled: enabled,
          standing: standing,
          verified: verified,
        ),
      ),
    );
  }
}
