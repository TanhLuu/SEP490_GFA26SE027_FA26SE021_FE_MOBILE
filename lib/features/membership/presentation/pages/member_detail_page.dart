import 'association_info_page.dart';
import 'membership_package_panel.dart';
import '../workflow_messages.dart';
import '../membership_presentation.dart';
import '../widgets/membership_history.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart'
    show CommunityScopeBloc, CommunityScopeLoadRequested;
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/date_format.dart';
import '../widgets/membership_pass.dart';

import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/d_list.dart' show dLargeTitleBar;
import '../../../../core/widgets/record_widgets.dart';
import '../../domain/membership_repository.dart';
import '../bloc/membership_blocs.dart';
import 'membership_page.dart';

class MemberDetailPage extends StatelessWidget {
  const MemberDetailPage({super.key, required this.id, this.packages = false});
  final String id;

  /// Opens on "Gói hội viên" rather than on the benefits.
  final bool packages;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        MemberDetailBloc(context.read<MembershipRepository>(), ownerCompanyId(context), id)
          ..add(MemberDetailLoadRequested()),
    child: _DetailView(packages: packages),
  );
}

/// Confirms closing the unpaid purchase before leaving; the server records the reason.
Future<bool> _confirmCancelPending(BuildContext context) => showConfirmSheet(
  context,
  title: 'Hủy khoản đang chờ và rời hiệp hội?',
  message:
      'Hệ thống sẽ đóng khoản chưa thanh toán rồi kết thúc tư cách hội viên. Nếu đã nhận tiền, hệ thống sẽ không hủy.',
  confirmLabel: 'Hủy khoản chờ và rời hiệp hội',
);

/// Leaves the association after confirming; offers to close an unpaid purchase first.
Future<void> _leave(BuildContext context, MemberDetailBloc bloc) async {
  if (!await showConfirmSheet(
    context,
    title: 'Rời hiệp hội?',
    message:
        'Bạn sẽ mất quyền lợi của gói đang dùng và cả kỳ đã trả trước. Hệ thống không tự hoàn phí. Muốn tham gia lại, bạn cần xin gia nhập và mua gói mới.',
    confirmLabel: 'Rời hiệp hội',
  )) {
    return;
  }
  if (!context.mounted) return;
  // The association tab no longer lists an association once it has been left.
  final scope = context.read<CommunityScopeBloc?>();
  await bloc.ask(MemberDetailLeaveRequested());
  if (context.mounted && bloc.state.failure?.code == 'MEMBERSHIP_PAYMENT_IN_PROGRESS') {
    if (await _confirmCancelPending(context)) {
      await bloc.ask(MemberDetailLeaveCancellingPendingRequested());
    }
  }
  scope?.add(CommunityScopeLoadRequested());
}

/// Three actions in plain sight: the association's introduction and contacts, reporting a
/// problem to it, and leaving it.
class _MembershipActions extends StatelessWidget {
  const _MembershipActions({required this.member, required this.canLeave, this.onLeave});
  final MembershipRecord member;
  final bool canLeave;
  final VoidCallback? onLeave;

  @override
  Widget build(BuildContext context) {
    final tenantId = member.tenantId;
    final List<({IconData icon, String label, bool danger, VoidCallback? onTap})> actions = [
      (
        icon: Icons.info_outline_rounded,
        label: 'Thông tin\nhiệp hội',
        danger: false,
        onTap: () => showAssociationInfo(context, tenantId: tenantId, name: member.tenantName),
      ),
      (
        icon: Icons.support_agent_outlined,
        label: 'Báo vấn đề',
        danger: false,
        onTap: () => context.push(
          Uri(path: '/support', queryParameters: {'associationId': tenantId}).toString(),
        ),
      ),
      if (canLeave)
        (icon: Icons.logout_rounded, label: 'Rời hiệp hội', danger: true, onTap: onLeave),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, action) in actions.indexed) ...[
          if (index > 0) const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              button: true,
              label: action.label.replaceAll('\n', ' '),
              excludeSemantics: true,
              child: Material(
                color: action.danger ? AppColors.dangerSurface : AppColors.card,
                borderRadius: const BorderRadius.all(Radius.circular(16)),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: action.onTap,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 88),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            action.icon,
                            size: 24,
                            color: action.danger ? AppColors.dangerAction : AppColors.textPrimary,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            action.label,
                            textAlign: TextAlign.center,
                            style: AppTypography.bodySemiBold.copyWith(
                              fontSize: 13.5,
                              height: 1.25,
                              color: action.danger ? AppColors.dangerAction : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _DetailView extends StatelessWidget {
  const _DetailView({required this.packages});
  final bool packages;

  @override
  Widget build(BuildContext context) => BlocBuilder<MemberDetailBloc, MemberDetailState>(
    builder: (context, state) {
      final bloc = context.read<MemberDetailBloc>();
      return Scaffold(
        appBar: dLargeTitleBar(
          'Hội viên của tôi',
          actions: [
            IconButton(
              tooltip: 'Tải lại',
              onPressed: state.busy ? null : () => bloc.add(MemberDetailLoadRequested()),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            if (state.loading || state.busy) const LinearProgressIndicator(),
            if (state.failure != null)
              RecordError(
                failure: state.failure!,
                reload: () => bloc.add(MemberDetailLoadRequested()),
                message: workflowFailure(state.failure!),
              ),
            if (state.member != null) ...[
              _Pass(member: state.member!, membershipId: bloc.id),
              // Always in view under the card: the association, help, and leaving it.
              _MembershipActions(
                member: state.member!,
                canLeave: state.member!.status != 'CANCELLED',
                onLeave: state.writable ? () => _leave(context, bloc) : null,
              ),
              const SizedBox(height: AppSpacing.s4),
              MembershipPackagePanel(
                key: ObjectKey(state.member),
                companyId: bloc.companyId,
                member: state.member!,
                showPackages: packages,
                onChanged: () => bloc.add(MemberDetailLoadRequested()),
                historyFooter: MembershipHistory(
                  companyId: bloc.companyId,
                  membershipId: bloc.id,
                  key: ObjectKey(state.member),
                  suspended: state.member!.status == 'SUSPENDED',
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}

/// The membership as a pass: association and status on the band; package and term underneath.
class _Pass extends StatelessWidget {
  const _Pass({required this.member, required this.membershipId});
  final MembershipRecord member;
  final String membershipId;

  @override
  Widget build(BuildContext context) {
    final status = member.status;
    final package = member.packageName;
    String day(String key) =>
        formatDateTime(DateTime.tryParse(member.text(key)))?.split(' ').first ?? '—';
    return MembershipPass(
      associationName: member.tenantName,
      tenantId: member.tenantId,
      statusLabel: membershipStatusLabels[status] ?? status,
      active: status == 'ACTIVE',
      band: [
        PassFacts([
          ('Gói hiện tại', package.isEmpty ? 'Chưa chọn gói' : package),
          if (member.currentTermEndsAt != null)
            ('Kỳ đang dùng', '${day('currentTermStartsAt')} – ${day('currentTermEndsAt')}'),
        ]),
      ],
      stub: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (status == 'PENDING_FEE')
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Text(
                'Hiệp hội đã chấp nhận. Chọn gói và thanh toán để kích hoạt quyền hội viên.',
                style: AppTypography.bodyMedium.copyWith(color: passMuted),
              ),
            ),
          if (member.billingInvoiceId != null)
            PassLink(
              label: 'Khoản phí & thanh toán',
              onTap: () async {
                await context.push('/payments/membership/$membershipId');
                if (context.mounted) {
                  await context.read<MemberDetailBloc>().ask(MemberDetailLoadRequested());
                }
              },
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: Text(
                'Kích hoạt ${day('activatedAt')}',
                style: AppTypography.caption.copyWith(color: passMuted),
              ),
            ),
        ],
      ),
    );
  }
}
