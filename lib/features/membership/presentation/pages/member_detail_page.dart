import 'membership_package_panel.dart';
import '../workflow_messages.dart';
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

class _DetailView extends StatelessWidget {
  const _DetailView();
  @override
  Widget build(BuildContext context) => BlocBuilder<MemberDetailCubit, MemberDetailState>(
    builder: (context, state) {
      final cubit = context.read<MemberDetailCubit>();
      return Scaffold(
        appBar: AppBar(
          title: const Text('Chi tiết hội viên'),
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
                status: textOf(state.member!, 'status'),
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
                    const Text('Đang chờ phí. Trạng thái hội viên chỉ đổi khi hệ thống xác nhận.'),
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
