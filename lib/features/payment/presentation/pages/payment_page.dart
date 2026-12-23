import 'membership_payment_view.dart';
import '../membership_checkout_request.dart';
import 'package:bizconnect_mobile/features/membership/membership_api.dart';
import 'package:flutter/material.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_colors.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_spacing.dart';

import '../../../../core/widgets/d_list.dart';
import '../../../../core/widgets/record_widgets.dart';
import 'package:bizconnect_mobile/features/auth/auth_api.dart';
import '../../../membership/domain/membership_repository.dart';
import '../../domain/payment_repository.dart';
import '../bloc/payment_bloc.dart';
import '../widgets/transaction_history.dart';
import '../bloc/invoice_history_bloc.dart';
import '../../../../app/router/business_shell.dart';

/// `Thanh toán`: the Company's invoice history (as on BizConnect Web) and fees per membership.
class PaymentsPage extends StatelessWidget {
  const PaymentsPage({super.key});
  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) =>
            MembershipListBloc(context.read<MembershipRepository>(), ownerCompanyId(context))
              ..add(MembershipListLoadRequested()),
      ),
      BlocProvider(
        create: (_) =>
            InvoiceHistoryBloc(context.read<PaymentRepository>(), ownerCompanyId(context))
              ..add(InvoiceHistoryLoadRequested()),
      ),
    ],
    child: DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: businessAppBar(context, AppBar(title: const Text('Thanh toán'))),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 4, AppSpacing.screen, 4),
              child: DecoratedBox(
                decoration: BoxDecoration(color: AppColors.subtle, borderRadius: AppRadius.lg),
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: TabBar(
                    tabAlignment: TabAlignment.fill,
                    dividerColor: Colors.transparent,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicator: BoxDecoration(
                      color: AppColors.isDark ? AppColors.primaryContainer : AppColors.surface,
                      borderRadius: AppRadius.md,
                      boxShadow: [AppColors.cardShadow],
                    ),
                    labelColor: AppColors.textPrimary,
                    unselectedLabelColor: AppColors.textSecondary,
                    tabs: const [
                      Tab(height: 40, child: _TabName('Lịch sử giao dịch')),
                      Tab(height: 40, child: _TabName('Theo hiệp hội')),
                    ],
                  ),
                ),
              ),
            ),
            const Expanded(child: TabBarView(children: [TransactionHistory(), _MembershipFees()])),
          ],
        ),
      ),
    ),
  );
}

/// A tab name that shrinks to its half of the bar instead of being cut at large text sizes.
class _TabName extends StatelessWidget {
  const _TabName(this.text);
  final String text;
  @override
  Widget build(BuildContext context) =>
      FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1));
}

/// Fees grouped by membership: opens each membership's payment page.
class _MembershipFees extends StatelessWidget {
  const _MembershipFees();
  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: BlocBuilder<MembershipListBloc, MembershipListState>(
      builder: (context, state) {
        final bloc = context.read<MembershipListBloc>();
        return RefreshIndicator(
          onRefresh: () => bloc.ask(MembershipListLoadRequested()),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              if (state.loading) const LinearProgressIndicator(),
              if (state.failure != null)
                RecordError(
                  failure: state.failure!,
                  reload: () => bloc.add(MembershipListLoadRequested()),
                  message: workflowFailure(state.failure!),
                ),
              if (!state.loading && state.failure == null && state.rows.isEmpty)
                const RecordCard(title: 'Chưa tham gia hiệp hội nào'),
              for (final (index, member) in state.rows.indexed)
                DListRow(
                  // The association's name, never its internal identifier.
                  title: member.tenantName.isEmpty ? 'Hiệp hội' : member.tenantName,
                  lead: statusLabel(member.status),
                  leadColor: dStatusColor(member.status),
                  subtitle: member.billingInvoiceId == null
                      ? (member.status == 'PENDING_FEE'
                            ? 'Hóa đơn đang chờ được tạo. Liên hệ hiệp hội nếu cần hỗ trợ.'
                            : 'Chưa có hóa đơn liên kết.')
                      : 'Khoản phí và lịch sử',
                  last: index == state.rows.length - 1,
                  onTap: member.billingInvoiceId == null
                      ? null
                      : () async {
                          final history = context.read<InvoiceHistoryBloc>();
                          await context.push('/payments/membership/${member.membershipId}');
                          // The fee may have been paid or its request cancelled there.
                          if (!context.mounted) return;
                          bloc.add(MembershipListLoadRequested());
                          history.add(InvoiceHistoryLoadRequested());
                        },
                ),
              if (state.hasMore)
                TextButton(
                  onPressed: state.loading
                      ? null
                      : () => bloc.add(MembershipListLoadRequested(more: true)),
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
    create: (_) => PaymentBloc(
      context.read<PaymentRepository>(),
      context.read<MembershipRepository>(),
      context.read<AuthBloc>().state.account!.id,
      ownerCompanyId(context),
      membershipId,
    )..add(PaymentLoadRequested()),
    child: MembershipPaymentView(checkout: checkout),
  );
}
