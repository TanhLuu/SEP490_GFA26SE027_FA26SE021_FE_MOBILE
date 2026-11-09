import 'membership_payment_view.dart';
import '../membership_checkout_request.dart';
import '../../../membership/presentation/workflow_messages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../membership/data/membership_repository.dart';
import '../../../membership/presentation/bloc/membership_cubits.dart';
import '../../../membership/presentation/pages/membership_page.dart';
import '../../data/payment_repository.dart';
import '../bloc/payment_cubit.dart';
import '../widgets/transaction_history.dart';
import '../bloc/invoice_history_cubit.dart';
import '../../../../app/router/business_shell.dart';

/// `Thanh toán`: the Company's invoice history (as on BizConnect Web) and fees per membership.
class PaymentsPage extends StatelessWidget {
  const PaymentsPage({super.key});
  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) =>
            MembershipListCubit(context.read<MembershipRepository>(), ownerCompanyId(context))
              ..load(),
      ),
      BlocProvider(
        create: (_) =>
            InvoiceHistoryCubit(context.read<PaymentRepository>(), ownerCompanyId(context))..load(),
      ),
    ],
    child: DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: businessAppBar(context, AppBar(title: const Text('Thanh toán'))),
        body: const Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(AppSpacing.screen, 4, AppSpacing.screen, 0),
              child: TabBar(
                tabAlignment: TabAlignment.fill,
                tabs: [
                  Tab(text: 'Lịch sử giao dịch'),
                  Tab(text: 'Theo hội viên'),
                ],
              ),
            ),
            Expanded(child: TabBarView(children: [TransactionHistory(), _MembershipFees()])),
          ],
        ),
      ),
    ),
  );
}

/// Fees grouped by membership: opens each membership's payment page.
class _MembershipFees extends StatelessWidget {
  const _MembershipFees();
  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: BlocBuilder<MembershipListCubit, MembershipListState>(
      builder: (context, state) {
        final cubit = context.read<MembershipListCubit>();
        return RefreshIndicator(
          onRefresh: cubit.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
              if (state.loading) const LinearProgressIndicator(),
              if (state.failure != null)
                RecordError(
                  failure: state.failure!,
                  reload: cubit.load,
                  message: workflowFailure(state.failure!),
                ),
              if (!state.loading && state.rows.isEmpty)
                const RecordCard(title: 'Chưa có hội viên để xem khoản phí'),
              for (final member in state.rows)
                RecordCard(
                  // The association's name, never its internal identifier.
                  title: textOf(member, 'tenantName').isEmpty
                      ? 'Hiệp hội'
                      : textOf(member, 'tenantName'),
                  status: textOf(member, 'status'),
                  children: [
                    if (member['billingInvoiceId'] == null)
                      Text(
                        member['status'] == 'PENDING_FEE'
                            ? 'Hóa đơn đang chờ được tạo. Liên hệ hiệp hội nếu cần hỗ trợ.'
                            : 'Chưa có hóa đơn liên kết.',
                      )
                    else
                      FilledButton(
                        onPressed: () =>
                            context.push('/payments/membership/${member['membershipId']}'),
                        child: const Text('Khoản phí và lịch sử'),
                      ),
                  ],
                ),
              if (state.hasMore)
                TextButton(
                  onPressed: state.loading ? null : () => cubit.load(more: true),
                  child: const Text('Tải thêm'),
                ),
            ],
          ),
        );
      },
    ),
  );
}

class PaymentPage extends StatelessWidget {
  const PaymentPage({super.key, required this.membershipId, this.checkout});
  final MembershipCheckoutRequest? checkout;
  final String membershipId;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => PaymentCubit(
      context.read<PaymentRepository>(),
      context.read<MembershipRepository>(),
      context.read<AuthBloc>().state.account!.id,
      ownerCompanyId(context),
      membershipId,
    )..load(),
    child: MembershipPaymentView(checkout: checkout),
  );
}
