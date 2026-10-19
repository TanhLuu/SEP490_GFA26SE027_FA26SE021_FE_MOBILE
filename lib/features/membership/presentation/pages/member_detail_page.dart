import 'membership_package_panel.dart';
import '../workflow_messages.dart';
import '../membership_presentation.dart';
import '../widgets/membership_history.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_spacing.dart';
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
              RecordCard(
                title: textOf(state.member!, 'tenantName'),
                status:
                    membershipStatusLabels[textOf(state.member!, 'status')] ??
                    textOf(state.member!, 'status'),
                children: [
                  RecordFacts(
                    row: state.member!,
                    fields: const {
                      'tenantName': 'Hiệp hội',
                      'packageName': 'Gói hội viên',
                      'startsAt': 'Bắt đầu',
                      'endsAt': 'Kết thúc',
                      'activatedAt': 'Kích hoạt',
                    },
                  ),
                  if (state.member!['status'] == 'PENDING_FEE')
                    const Text(
                      'Hiệp hội đã chấp nhận. Chọn gói và thanh toán để kích hoạt quyền hội viên.',
                    ),
                  if (state.member!['billingInvoiceId'] != null)
                    FilledButton(
                      onPressed: () => context.push('/payments/membership/${cubit.id}'),
                      child: const Text('Xem khoản phí / thanh toán'),
                    ),
                ],
              ),
              MembershipPackagePanel(
                key: ValueKey(state.member!['version']),
                companyId: cubit.companyId,
                member: state.member!,
              ),
              MembershipHistory(
                companyId: cubit.companyId,
                membershipId: cubit.id,
                key: ValueKey('history-${state.member!['version']}'),
                suspended: state.member!['status'] == 'SUSPENDED',
              ),
              if (state.member!['status'] != 'CANCELLED')
                OutlinedButton(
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
