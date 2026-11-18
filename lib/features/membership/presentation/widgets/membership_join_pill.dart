import 'package:flutter/material.dart';

import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/d_list.dart' show DHeaderPill;

import 'membership_join_links.dart';

/// "+ Tham gia" in the header of the association list: finding an association, the requests
/// sent and the invitations received, in a sheet.
class MembershipJoinPill extends StatelessWidget {
  const MembershipJoinPill({super.key});

  @override
  Widget build(BuildContext context) => DHeaderPill(
    label: 'Tham gia',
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
  );
}
