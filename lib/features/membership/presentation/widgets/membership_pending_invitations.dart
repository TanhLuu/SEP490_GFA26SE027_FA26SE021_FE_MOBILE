import 'association_tint.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/record_widgets.dart';

import '../../domain/membership_repository.dart';
import '../bloc/membership_blocs.dart';
import '../membership_routes.dart';

import '../pages/membership_page_helpers.dart';
import 'open_member_detail.dart';

/// Invitations still waiting for an answer, as rows under the cards (design D).
class MembershipPendingInvitations extends StatelessWidget {
  const MembershipPendingInvitations({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => MembershipListBloc(
      context.read<MembershipRepository>(),
      ownerCompanyId(context),
      invitations: true,
    )..add(MembershipListLoadRequested()),
    child: BlocBuilder<MembershipListBloc, MembershipListState>(
      builder: (context, state) {
        final pending = [
          for (final item in state.rows)
            if (item.effectiveStatus == 'PENDING') item.invitation!,
        ];
        if (pending.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionTitle('Lời mời'),
            for (final (index, row) in pending.indexed)
              DecoratedBox(
                decoration: BoxDecoration(
                  border: index == pending.length - 1
                      ? null
                      : Border(bottom: BorderSide(color: AppColors.border)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    children: [
                      AssociationMark(tenantId: row.tenantId, name: row.tenantName),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              row.tenantName,
                              style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w600),
                            ),
                            Text(
                              'Mời doanh nghiệp tham gia · ${factValue('createdAt', row.createdAt).split(' ').first}',
                              style: AppTypography.caption,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          textStyle: AppTypography.bodySemiBold.copyWith(fontSize: 14),
                        ),
                        onPressed: () => openMemberDetail(context, invitationsPath),
                        child: const Text('Xem'),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.s3),
          ],
        );
      },
    ),
  );
}
