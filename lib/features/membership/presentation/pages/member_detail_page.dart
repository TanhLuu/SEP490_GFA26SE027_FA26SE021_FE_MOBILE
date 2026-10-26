import '../../../support/presentation/report_support_problem.dart';
import 'membership_package_panel.dart';
import '../workflow_messages.dart';
import '../membership_presentation.dart';
import '../widgets/membership_history.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/date_format.dart';
import '../widgets/membership_pass.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../data/membership_repository.dart';
import '../bloc/membership_cubits.dart';
import 'membership_page.dart';

class MemberDetailPage extends StatelessWidget {
  const MemberDetailPage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        MemberDetailCubit(context.read<MembershipRepository>(), ownerCompanyId(context), id)
          ..load(),
    child: const _DetailView(),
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

class _DetailView extends StatelessWidget {
  const _DetailView();
  @override
  Widget build(BuildContext context) => BlocBuilder<MemberDetailCubit, MemberDetailState>(
    builder: (context, state) {
      final cubit = context.read<MemberDetailCubit>();
      return Scaffold(
        appBar: AppBar(
          title: const Text('Hiệp hội & gói đang sử dụng'),
          actions: [
            IconButton(
              tooltip: 'Tải lại',
              onPressed: state.busy ? null : cubit.load,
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
                reload: cubit.load,
                message: workflowFailure(state.failure!),
              ),
            if (state.member != null) ...[
              _Pass(member: state.member!, membershipId: cubit.id),
              ReportSupportProblem(
                category: 'MEMBERSHIP_RENEWAL',
                relatedId: cubit.id,
                tenantId: textOf(state.member!, 'tenantId'),
                source: 'Chi tiết hội viên',
              ),
              MembershipPackagePanel(
                key: ValueKey(state.member!['version']),
                companyId: cubit.companyId,
                member: state.member!,
                historyFooter: MembershipHistory(
                  companyId: cubit.companyId,
                  membershipId: cubit.id,
                  key: ValueKey('history-${state.member!['version']}'),
                  suspended: state.member!['status'] == 'SUSPENDED',
                ),
              ),
              const SizedBox(height: AppSpacing.s6),
              if (state.member!['status'] != 'CANCELLED')
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: AppColors.dangerAction),
                  onPressed: !state.writable
                      ? null
                      : () async {
                          if (await showConfirmSheet(
                            context,
                            title: 'Rời hiệp hội?',
                            message:
                                'Quyền hội viên sẽ kết thúc ngay. Muốn tham gia lại, bạn cần xin gia nhập và mua gói mới.',
                            confirmLabel: 'Rời hiệp hội',
                          )) {
                            await cubit.leave();
                            if (!context.mounted ||
                                cubit.state.failure?.code != 'MEMBERSHIP_PAYMENT_IN_PROGRESS') {
                              return;
                            }
                            if (await _confirmCancelPending(context)) {
                              await cubit.leaveCancellingPending();
                            }
                          }
                        },
                  child: const Text('Rời hiệp hội'),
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
  final Json member;
  final String membershipId;

  @override
  Widget build(BuildContext context) {
    final status = textOf(member, 'status');
    final package = textOf(member, 'packageName');
    String day(String key) =>
        formatDateTime(DateTime.tryParse(textOf(member, key)))?.split(' ').first ?? '—';
    return MembershipPass(
      associationName: textOf(member, 'tenantName'),
      statusLabel: membershipStatusLabels[status] ?? status,
      active: status == 'ACTIVE',
      band: [
        PassFacts([
          ('Gói hội viên', package.isEmpty ? 'Chưa chọn gói' : package),
          if (member['endsAt'] != null) ('Hiệu lực', '${day('startsAt')} – ${day('endsAt')}'),
        ]),
      ],
      stub: Padding(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (status == 'PENDING_FEE')
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s3),
                child: Text(
                  'Hiệp hội đã chấp nhận. Chọn gói và thanh toán để kích hoạt quyền hội viên.',
                  style: AppTypography.bodyMedium,
                ),
              ),
            if (member['billingInvoiceId'] != null)
              OutlinedButton.icon(
                onPressed: () => context.push('/payments/membership/$membershipId'),
                icon: const Icon(Icons.receipt_long_outlined, size: 19),
                label: const Text('Xem khoản phí / thanh toán'),
              )
            else
              Text('Kích hoạt ${day('activatedAt')}', style: AppTypography.caption),
          ],
        ),
      ),
    );
  }
}
