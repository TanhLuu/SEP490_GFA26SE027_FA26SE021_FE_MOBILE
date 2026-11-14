import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/record_widgets.dart';
import 'package:bizconnect_mobile/features/auth/auth_api.dart';

import 'package:bizconnect_mobile/features/company/company_api.dart';

import 'package:bizconnect_mobile/features/membership/membership_api.dart';

import 'package:bizconnect_mobile/features/payment/payment_api.dart';
import '../bloc/home_overview_bloc.dart';
import 'business_home_today_header.dart';
import 'business_home_due_card.dart';
import 'business_home_upcoming.dart';
import 'business_home_group.dart';
import 'business_home_row.dart';
import 'business_home_row_tone.dart';

class BusinessHomeView extends StatelessWidget {
  const BusinessHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final name = context.select((AuthBloc bloc) => bloc.state.account?.displayName);
    return BlocBuilder<HomeOverviewBloc, HomeOverviewState>(
      builder: (context, state) {
        final bloc = context.read<HomeOverviewBloc>();
        final follow = [
          (
            icon: Icons.receipt_long_outlined,
            label: 'Khoản phí chờ thanh toán',
            count: state.awaitingPayment.length,
            gold: true,
            onTap: () => context.go(paymentsPath),
          ),
          (
            icon: Icons.edit_note_rounded,
            label: 'Yêu cầu gia nhập chưa gửi',
            count: state.draftApplications,
            gold: false,
            onTap: () => context.go(applicationsPath),
          ),
          (
            icon: Icons.mail_outline_rounded,
            label: 'Lời mời đang chờ phản hồi',
            count: state.pendingInvitations,
            gold: false,
            onTap: () => context.go(invitationsPath),
          ),
        ];
        final followTotal = follow.fold<int>(0, (sum, item) => sum + item.count);
        return _HomeScaffold(
          bloc: bloc,
          name: name,
          followTotal: followTotal,
          follow: follow,
          state: state,
        );
      },
    );
  }
}

class _HomeScaffold extends StatelessWidget {
  const _HomeScaffold({
    required this.bloc,
    required this.name,
    required this.followTotal,
    required this.follow,
    required this.state,
  });

  final HomeOverviewBloc bloc;
  final String? name;
  final int followTotal;
  final List<({int count, bool gold, IconData icon, String label, void Function() onTap})> follow;
  final HomeOverviewState state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => bloc.ask(HomeOverviewLoadRequested()),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, AppSpacing.s8),
            children: [
              FadeSlideIn(child: BusinessHomeTodayHeader(name: name)),
              const SizedBox(height: 22),
              const CompanySuspensionNotice(),
              if (state.loading && state.memberships.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(bottom: AppSpacing.s3),
                  child: LinearProgressIndicator(),
                ),
              if (state.failure != null)
                RecordError(
                  failure: state.failure!,
                  reload: () => bloc.add(HomeOverviewLoadRequested()),
                  message: workflowFailure(state.failure!),
                ),
              // The one thing that needs the owner now, on an ink card.
              if (state.awaitingPayment.isNotEmpty)
                FadeSlideIn(
                  delay: const Duration(milliseconds: 80),
                  child: BusinessHomeDueCard(
                    member: state.awaitingPayment.first,
                    others: state.awaitingPayment.length - 1,
                  ),
                ),
              if (state.loaded && state.memberships.isEmpty) const _NoMembershipPanel(),
              FadeSlideIn(
                delay: const Duration(milliseconds: 120),
                child: BusinessHomeUpcoming(memberships: state.memberships),
              ),
              // Requests and invitations still waiting (fees are on the ink card above).
              if (state.loaded && followTotal > 0) ...[
                const SizedBox(height: 26),
                SectionTitle(
                  'Cần theo dõi',
                  trailing: Text('$followTotal việc', style: AppTypography.caption),
                ),
                _FollowUpGroup(follow: follow),
              ],
              if (state.membershipTotal > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 18),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => context.go(membershipsPath),
                      child: Text('Xem ${state.membershipTotal} hiệp hội của bạn'),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoMembershipPanel extends StatelessWidget {
  const _NoMembershipPanel();

  @override
  Widget build(BuildContext context) {
    return AppPanel(
      children: [
        EmptyBlock(
          icon: Icons.groups_outlined,
          title: 'Chưa tham gia hiệp hội nào',
          message: 'Tìm hiệp hội phù hợp và gửi yêu cầu gia nhập.',
          action: FilledButton(
            onPressed: () => context.push(intakePath),
            child: const Text('Tìm hiệp hội để tham gia'),
          ),
        ),
      ],
    );
  }
}

class _FollowUpGroup extends StatelessWidget {
  const _FollowUpGroup({required this.follow});

  final List<({int count, bool gold, IconData icon, String label, void Function() onTap})> follow;

  @override
  Widget build(BuildContext context) {
    return BusinessHomeGroup(
      children: [
        for (final item in follow)
          if (item.count > 0)
            BusinessHomeRow(
              icon: item.icon,
              tone: item.gold ? BusinessHomeRowTone.gold : BusinessHomeRowTone.brand,
              title: item.label,
              count: item.count,
              onTap: item.onTap,
            ),
      ],
    );
  }
}
