import '../workflow_messages.dart';

import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_spacing.dart';

import '../../../../core/widgets/record_widgets.dart';

import '../bloc/membership_cubits.dart';
import '../membership_routes.dart';

import 'membership_request_row.dart';
import 'membership_member_row.dart';
import 'membership_association_list.dart';
import 'membership_find_association_tile.dart';
import 'membership_pending_invitations.dart';

class MembershipListContent extends StatelessWidget {
  const MembershipListContent({
    super.key,
    required this.cubit,
    required this.invitations,
    required this.applications,
    required this.state,
  });

  final MembershipListCubit cubit;
  final bool invitations;
  final bool applications;

  final MembershipListState state;

  @override
  Widget build(BuildContext context) {
    final cubit = this.cubit;
    final invitations = this.invitations;
    final applications = this.applications;
    final state = this.state;
    return RefreshIndicator(
      onRefresh: cubit.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          if (state.loading || state.busy) const LinearProgressIndicator(),
          if (state.failure != null)
            RecordError(
              failure: state.failure!,
              reload: cubit.load,
              message: workflowFailure(state.failure!),
            ),
          if (!state.loading && state.rows.isEmpty && state.failure == null)
            AppPanel(
              children: [
                EmptyBlock(
                  icon: invitations ? Icons.mail_outline : Icons.groups_outlined,
                  title: applications
                      ? 'Chưa có hồ sơ gia nhập'
                      : invitations
                      ? 'Chưa có lời mời'
                      : 'Chưa tham gia hiệp hội nào',
                  message:
                      'Tìm hiệp hội phù hợp, gửi yêu cầu, chờ chấp nhận rồi chọn gói và thanh toán.',
                  action: applications || invitations
                      ? null
                      : FilledButton(
                          onPressed: () => context.push(intakePath),
                          child: const Text('Tìm hiệp hội để tham gia'),
                        ),
                ),
              ],
            ),
          for (final item in state.rows)
            if (applications)
              MembershipRequestRow(item: item)
            else if (invitations)
              MembershipMemberRow(item: item, invitation: invitations, state: state),
          if (!applications && !invitations && state.rows.isNotEmpty)
            MembershipAssociationList(rows: state.rows, total: state.total),
          if (state.hasMore)
            TextButton(
              onPressed: state.loading || state.busy ? null : () => cubit.load(more: true),
              child: const Text('Tải thêm'),
            ),
          if ((applications || invitations) &&
              !state.loading &&
              state.rows.isEmpty &&
              state.failure == null) ...[
            const SizedBox(height: AppSpacing.s2),
            const MembershipFindAssociationTile(),
          ] else if (!applications && !invitations) ...[
            const MembershipPendingInvitations(),
          ],
        ],
      ),
    );
  }
}
