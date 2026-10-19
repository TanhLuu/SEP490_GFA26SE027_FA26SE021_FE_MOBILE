import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/business_shell.dart' show AccountMenuButton, HeaderFrame;
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../community/presentation/community_routes.dart';
import '../../../community/presentation/widgets/business_association_bar.dart';
import '../../../company/presentation/widgets/company_standing.dart';
import '../../../membership/data/membership_repository.dart';
import '../../../membership/presentation/membership_presentation.dart';
import '../../../membership/presentation/membership_routes.dart';
import '../../../membership/presentation/pages/membership_page.dart' show ownerCompanyId;
import '../../../membership/presentation/workflow_messages.dart';
import '../../../networking/presentation/networking_routes.dart';
import '../../../notification/presentation/notification_pages.dart';
import '../../../payment/presentation/payment_routes.dart';
import '../bloc/home_overview_cubit.dart';

/// `/home`: the Business home — a navy welcome block, what to follow, the membership in force,
/// association activity and B2B shortcuts.
class BusinessHomePage extends StatelessWidget {
  const BusinessHomePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => HomeOverviewCubit(_memberships(context), ownerCompanyId(context))..load(),
    child: const _HomeView(),
  );

  static MembershipRepository? _memberships(BuildContext context) {
    try {
      return context.read<MembershipRepository>();
    } on ProviderNotFoundException {
      return null;
    }
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  @override
  Widget build(BuildContext context) {
    final name = context.select((AuthBloc bloc) => bloc.state.account?.displayName);
    return BlocBuilder<HomeOverviewCubit, HomeOverviewState>(
      builder: (context, state) {
        final cubit = context.read<HomeOverviewCubit>();
        final followTotal =
            state.awaitingPayment.length + state.draftApplications + state.pendingInvitations;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            body: RefreshIndicator(
              onRefresh: cubit.load,
              child: ListView(
                padding: const EdgeInsets.only(bottom: AppSpacing.s8),
                children: [
                  _Hero(name: name),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const CompanySuspensionNotice(),
                        if (state.loading && state.memberships.isEmpty)
                          const Padding(
                            padding: EdgeInsets.only(bottom: AppSpacing.s3),
                            child: LinearProgressIndicator(),
                          ),
                        if (state.failure != null)
                          RecordError(
                            failure: state.failure!,
                            reload: cubit.load,
                            message: workflowFailure(state.failure!),
                          ),
                        SectionTitle(
                          'Việc cần theo dõi',
                          trailing: state.loaded && followTotal == 0
                              ? Text(
                                  'Mọi thứ đã ổn',
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.successText,
                                    fontWeight: FontWeight.w600,
                                  ),
                                )
                              : null,
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: _FollowTile(
                                label: 'Khoản phí chờ thanh toán',
                                count: state.awaitingPayment.length,
                                onTap: () => context.go(paymentsPath),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _FollowTile(
                                label: 'Yêu cầu gia nhập chưa gửi',
                                count: state.draftApplications,
                                onTap: () => context.go(applicationsPath),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _FollowTile(
                                label: 'Lời mời đang chờ phản hồi',
                                count: state.pendingInvitations,
                                onTap: () => context.go(invitationsPath),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        if (state.loaded && state.memberships.isEmpty)
                          AppPanel(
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
                          ),
                        for (final member in state.memberships.take(2))
                          _MembershipCard(member: member),
                        if (state.membershipTotal > 2)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () => context.go(membershipsPath),
                              child: Text('Xem tất cả ${state.membershipTotal} hiệp hội'),
                            ),
                          ),
                        const SectionTitle('Hoạt động hiệp hội'),
                        Row(
                          children: [
                            Expanded(
                              child: _Shortcut(
                                icon: Icons.article_outlined,
                                label: 'Tin tức',
                                onTap: () => context.go(communityNewsPath),
                              ),
                            ),
                            Expanded(
                              child: _Shortcut(
                                icon: Icons.fact_check_outlined,
                                label: 'Khảo sát',
                                onTap: () => context.go(communitySurveysPath),
                              ),
                            ),
                            Expanded(
                              child: _Shortcut(
                                icon: Icons.how_to_vote_outlined,
                                label: 'Biểu quyết',
                                onTap: () => context.go(communityVotingPath),
                              ),
                            ),
                            Expanded(
                              child: _Shortcut(
                                icon: Icons.event_outlined,
                                label: 'Sự kiện',
                                onTap: () => context.go(communityEventsPath),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        AppPanel(
                          title: 'Kết nối doanh nghiệp',
                          description: 'Giao thương B2B với doanh nghiệp trong hiệp hội.',
                          children: [
                            NavRow(
                              icon: Icons.campaign_outlined,
                              title: 'Bài đăng B2B',
                              subtitle: 'Nhu cầu mua, bán và hợp tác',
                              onTap: () => context.go(networkingNeedsPath),
                            ),
                            NavRow(
                              icon: Icons.auto_awesome_outlined,
                              title: 'Gợi ý đối tác',
                              subtitle: 'Doanh nghiệp phù hợp với nhu cầu của bạn',
                              onTap: () => context.go(networkingRecommendationsPath),
                            ),
                            NavRow(
                              icon: Icons.link_rounded,
                              title: 'Kết nối',
                              subtitle: 'Lời mời, trao đổi và kết quả',
                              onTap: () => context.go(networkingConnectionsPath),
                            ),
                            NavRow(
                              icon: Icons.qr_code_2_rounded,
                              title: 'Danh thiếp số',
                              subtitle: 'Chia sẻ và quét mã QR để kết nối',
                              onTap: () => context.go(networkingCardsPath),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Navy welcome block: brand, notifications, account, greeting and the association in view.
class _Hero extends StatelessWidget {
  const _Hero({required this.name});
  final String? name;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: AppColors.heroGradient,
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -110,
              top: -70,
              child: IgnorePointer(
                child: Container(
                  width: 280,
                  height: 280,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.accent.withValues(alpha: 0.22)),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, top + 12, 20, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                        ),
                        child: const Text(
                          'BC',
                          style: TextStyle(
                            fontFamily: AppTypography.serifFamily,
                            fontSize: 13,
                            letterSpacing: 1,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'BizConnect',
                          style: AppTypography.bodySemiBold.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textInverse,
                          ),
                        ),
                      ),
                      const HeaderFrame(onDark: true, child: NotificationBellButton()),
                      const SizedBox(width: 8),
                      const AccountMenuButton(onDark: true),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'TRANG CHỦ DOANH NGHIỆP',
                    style: AppTypography.eyebrow.copyWith(color: AppColors.accentOnDark),
                  ),
                  const SizedBox(height: 4),
                  Semantics(
                    header: true,
                    child: Text(
                      name == null || name!.isEmpty ? 'Xin chào' : 'Xin chào, $name',
                      style: AppTypography.brandTitle.copyWith(color: AppColors.textInverse),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Những việc cần theo dõi và hoạt động dành cho doanh nghiệp của bạn.',
                    style: AppTypography.bodyMedium.copyWith(color: AppColors.textInverseMuted),
                  ),
                  const SizedBox(height: 18),
                  const BusinessAssociationBar(location: '/home', onDark: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// White count tile of "Việc cần theo dõi"; a non-zero count is drawn in navy with a gold dot.
class _FollowTile extends StatelessWidget {
  const _FollowTile({required this.label, required this.count, required this.onTap});
  final String label;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$label: $count',
    excludeSemantics: true,
    child: Material(
      color: AppColors.surface,
      borderRadius: const BorderRadius.all(Radius.circular(18)),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: const BorderRadius.all(Radius.circular(18)),
        child: Container(
          constraints: const BoxConstraints(minHeight: 104),
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.all(Radius.circular(18)),
            boxShadow: [AppColors.cardShadow, AppColors.cardShadowSoft],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '$count',
                    style: AppTypography.titleLarge.copyWith(fontSize: 24, height: 1.2),
                  ),
                  if (count > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 3,
                style: AppTypography.caption.copyWith(fontSize: 11.5, height: 15 / 11.5),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Membership in force: package, association, status and how far the paid term has run.
class _MembershipCard extends StatelessWidget {
  const _MembershipCard({required this.member});
  final Json member;

  double? _progress() {
    final start = DateTime.tryParse(textOf(member, 'startsAt'));
    final end = DateTime.tryParse(textOf(member, 'endsAt'));
    if (start == null || end == null || !end.isAfter(start)) return null;
    final done = DateTime.now().difference(start).inMinutes / end.difference(start).inMinutes;
    return done.clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final status = textOf(member, 'status');
    final package = textOf(member, 'packageName');
    final tenant = textOf(member, 'tenantName');
    final progress = _progress();
    final start = formatDateTime(DateTime.tryParse(textOf(member, 'startsAt')));
    final end = formatDateTime(DateTime.tryParse(textOf(member, 'endsAt')));
    return AppPanel(
      onTap: () => context.push('/memberships/detail/${member['membershipId']}'),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'GÓI HỘI VIÊN',
                style: AppTypography.eyebrow.copyWith(letterSpacing: 1.6),
              ),
            ),
            StatusBadge(
              label: membershipStatusLabels[status] ?? statusLabel(status),
              tone: statusToneOf(status),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              package.isEmpty ? 'Chưa chọn gói' : package,
              style: AppTypography.titleSmall.copyWith(fontSize: 17),
            ),
            const SizedBox(height: 2),
            Text(tenant.isEmpty ? 'Hiệp hội' : tenant, style: AppTypography.caption),
          ],
        ),
        if (progress != null) ...[
          ClipRRect(
            borderRadius: AppRadius.pill,
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              color: AppColors.primary,
              backgroundColor: AppColors.secondary,
            ),
          ),
          Row(
            children: [
              Expanded(child: Text('Từ ${start!.split(' ').first}', style: AppTypography.caption)),
              Text('Đến ${end!.split(' ').first}', style: AppTypography.caption),
            ],
          ),
        ] else if (membershipNextSteps[status] != null)
          Text(
            membershipNextSteps[status]!,
            style: AppTypography.caption.copyWith(
              color: AppColors.link,
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );
  }
}

/// Square shortcut with a white icon tile and a label.
class _Shortcut extends StatelessWidget {
  const _Shortcut({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: AppRadius.lg,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s1),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.all(Radius.circular(18)),
              boxShadow: [AppColors.cardShadow, AppColors.cardShadowSoft],
            ),
            child: Icon(icon, size: 23, color: AppColors.primaryDeep),
          ),
          const SizedBox(height: AppSpacing.s2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    ),
  );
}
