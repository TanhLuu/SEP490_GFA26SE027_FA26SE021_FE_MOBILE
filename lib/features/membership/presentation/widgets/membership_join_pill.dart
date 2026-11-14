import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import 'membership_join_links.dart';

/// "+ Tham gia" in the header of the association list: finding an association, the requests
/// sent and the invitations received, in a sheet.
class MembershipJoinPill extends StatelessWidget {
  const MembershipJoinPill({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 4),
    child: Material(
      color: AppColors.primary,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showModalBottomSheet<void>(
          context: context,
          useSafeArea: true,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (sheet) => SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Gia nhập hiệp hội', style: AppTypography.titleMedium),
                  const SizedBox(height: 12),
                  const MembershipJoinLinks(),
                ],
              ),
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, size: 18, color: AppColors.onPrimary),
              const SizedBox(width: 4),
              Text(
                'Tham gia',
                style: AppTypography.bodySemiBold.copyWith(
                  fontSize: 14,
                  color: AppColors.onPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
