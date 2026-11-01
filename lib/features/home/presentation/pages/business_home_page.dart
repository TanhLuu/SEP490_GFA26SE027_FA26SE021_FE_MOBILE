import 'package:flutter/material.dart';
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
import '../../../../core/widgets/brand_mark.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../community/presentation/community_routes.dart';
import '../../../community/presentation/widgets/business_association_bar.dart';
import '../../../company/presentation/widgets/company_standing.dart';
import '../../../membership/data/membership_repository.dart';
import '../../../membership/presentation/membership_presentation.dart';
import '../../../membership/presentation/membership_routes.dart';
import '../../../membership/presentation/widgets/membership_pass.dart';
import '../../../membership/presentation/pages/membership_page.dart' show ownerCompanyId;
import '../../../membership/presentation/workflow_messages.dart';
import '../../../networking/presentation/networking_routes.dart';
import '../../../notification/presentation/notification_pages.dart';
import '../../../payment/presentation/payment_routes.dart';
import '../bloc/home_overview_cubit.dart';

/// `/home`: the Business home — greeting, the association in view, the membership pass, what to
/// follow, B2B shortcuts and association activity.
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
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: RefreshIndicator(
              onRefresh: cubit.load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, AppSpacing.s8),
                children: [
                  FadeSlideIn(child: _Greeting(name: name)),
                  const SizedBox(height: AppSpacing.s4),
                  const FadeSlideIn(
                    delay: Duration(milliseconds: 80),
                    child: BusinessAssociationBar(location: '/home'),
                  ),
                  const SizedBox(height: AppSpacing.s5),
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
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 160),
                      child: _HomePass(member: member),
                    ),
                  if (state.membershipTotal > 2)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => context.go(membershipsPath),
                        child: Text('Xem tất cả ${state.membershipTotal} hiệp hội'),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.s3),
                  SectionTitle(
                    'Việc cần theo dõi',
                    trailing: state.loaded && followTotal > 0
                        ? Text('$followTotal việc', style: AppTypography.caption)
                        : null,
                  ),
                  _Group(
                    children: [
                      if (state.loaded && followTotal == 0)
                        const _Row(
                          icon: Icons.check_rounded,
                          tone: _RowTone.success,
                          title: 'Mọi thứ đã ổn',
                          subtitle: 'Không có khoản phí, yêu cầu hay lời mời nào đang chờ.',
                        ),
                      for (final item in follow)
                        if (item.count > 0 || !state.loaded)
                          _Row(
                            icon: item.icon,
                            tone: item.gold ? _RowTone.gold : _RowTone.brand,
                            title: item.label,
                            count: item.count,
                            onTap: item.onTap,
                          ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s6),
                  const SectionTitle('Giao thương B2B'),
                  GridView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: AppSpacing.s3,
                      crossAxisSpacing: AppSpacing.s3,
                      mainAxisExtent:
                          128 * (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(1.0, 2.0),
                    ),
                    children: [
                      _Tile(
                        icon: Icons.work_outline_rounded,
                        delay: const Duration(milliseconds: 80),
                        title: 'Bài đăng B2B',
                        subtitle: 'Nhu cầu mua, bán và hợp tác',
                        onTap: () => context.go(networkingNeedsPath),
                      ),
                      _Tile(
                        icon: Icons.auto_awesome_outlined,
                        delay: const Duration(milliseconds: 160),
                        gold: true,
                        title: 'Gợi ý đối tác',
                        subtitle: 'Doanh nghiệp phù hợp với nhu cầu của bạn',
                        onTap: () => context.go(networkingRecommendationsPath),
                      ),
                      _Tile(
                        icon: Icons.link_rounded,
                        delay: const Duration(milliseconds: 240),
                        title: 'Kết nối',
                        subtitle: 'Lời mời, trao đổi và kết quả',
                        onTap: () => context.go(networkingConnectionsPath),
                      ),
                      _Tile(
                        icon: Icons.qr_code_2_rounded,
                        delay: const Duration(milliseconds: 320),
                        gold: true,
                        title: 'Danh thiếp số',
                        subtitle: 'Chia sẻ và quét mã QR để kết nối',
                        onTap: () => context.go(networkingCardsPath),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s6),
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
                          icon: Icons.event_outlined,
                          label: 'Sự kiện',
                          onTap: () => context.go(communityEventsPath),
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
                    ],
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

/// Greeting in the display face with notifications and the account menu beside it.
class _Greeting extends StatelessWidget {
  const _Greeting({required this.name});
  final String? name;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: BrandMark(business: true),
              ),
            ),
            SizedBox(width: AppSpacing.s2),
            HeaderFrame(child: NotificationBellButton()),
            SizedBox(width: AppSpacing.s2),
            AccountMenuButton(),
          ],
        ),
        const SizedBox(height: AppSpacing.s4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Semantics(
                  header: true,
                  child: Text(
                    name == null || name!.isEmpty ? 'Xin chào' : 'Xin chào, $name',
                    style: AppTypography.brandTitle.copyWith(
                      fontSize: 24,
                      height: 1.2,
                      color: AppColors.textStrong,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

/// The membership in force as a pass: package and end date on the band, status and the way to
/// its packages on the stub.
class _HomePass extends StatelessWidget {
  const _HomePass({required this.member});
  final Json member;

  @override
  Widget build(BuildContext context) {
    final status = textOf(member, 'status');
    final package = textOf(member, 'packageName');
    final tenant = textOf(member, 'tenantName');
    final end = formatDateTime(DateTime.tryParse(textOf(member, 'currentTermEndsAt')));
    final next = membershipNextSteps[status];
    void open() => context.push('/memberships/detail/${member['membershipId']}');
    return MembershipPass(
      associationName: tenant.isEmpty ? 'Hiệp hội' : tenant,
      statusLabel: membershipStatusLabels[status] ?? statusLabel(status),
      active: status == 'ACTIVE',
      stubOnBrand: true,
      onTap: open,
      band: [
        PassFacts([
          ('Gói hội viên', package.isEmpty ? 'Chưa chọn gói' : package),
          if (end != null) ('Kỳ hiện tại đến', end.split(' ').first),
        ]),
      ],
      stub: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 12, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                next ?? 'Xem gói và gia hạn',
                style: AppTypography.bodySemiBold.copyWith(
                  fontSize: 13.5,
                  color: AppColors.membershipInk,
                ),
              ),
            ),
            Icon(Icons.arrow_forward_rounded, size: 20, color: AppColors.membershipInk),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}

enum _RowTone { brand, gold, success }

/// A rounded group of rows separated by hairlines.
class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: AppRadius.xl,
      border: Border.all(color: AppColors.border),
    ),
    child: Material(
      type: MaterialType.transparency,
      borderRadius: AppRadius.xl,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 16, color: AppColors.border),
            children[i],
          ],
        ],
      ),
    ),
  );
}

/// One row of "Việc cần theo dõi": tinted icon, label, saffron counter.
class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.tone,
    required this.title,
    this.subtitle,
    this.count,
    this.onTap,
  });
  final IconData icon;
  final _RowTone tone;
  final String title;
  final String? subtitle;
  final int? count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: count == null ? title : '$title: $count',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 68),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppTypography.bodySemiBold.copyWith(fontSize: 15)),
                      if (subtitle != null) Text(subtitle!, style: AppTypography.caption),
                    ],
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: AppSpacing.s2),
                  count! > 0 ? CountBadge(count!) : Text('$count', style: AppTypography.caption),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// B2B shortcut tile: brand icon on top, title and description at the bottom.
class _Tile extends StatefulWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.gold = false,
    this.delay = Duration.zero,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool gold;
  final Duration delay;

  @override
  State<_Tile> createState() => _TileState();
}

class _TileState extends State<_Tile> {
  bool _pressed = false;
  @override
  Widget build(BuildContext context) => Material(
    color: _pressed ? AppColors.subtle : AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: AppRadius.lg,
      side: BorderSide(color: _pressed ? AppColors.accent : AppColors.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: widget.onTap,
      onHighlightChanged: (value) => setState(() => _pressed = value),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(widget.title, style: AppTypography.titleSmall),
            const SizedBox(height: AppSpacing.s2),
            Text(
              widget.subtitle,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption,
            ),
          ],
        ),
      ),
    ),
  );
}

/// Association activity shortcut: icon on a tinted square, label below.
class _Shortcut extends StatefulWidget {
  const _Shortcut({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  State<_Shortcut> createState() => _ShortcutState();
}

class _ShortcutState extends State<_Shortcut> {
  bool _pressed = false;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: widget.onTap,
    onHighlightChanged: (value) => setState(() => _pressed = value),
    borderRadius: AppRadius.md,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s1, vertical: AppSpacing.s3),
        child: Center(
          child: Text(
            widget.label,
            textAlign: TextAlign.center,
            style: AppTypography.bodySemiBold.copyWith(
              color: _pressed ? AppColors.accentStrong : AppColors.primary,
            ),
          ),
        ),
      ),
    ),
  );
}
