import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/access_context.dart';
import '../../core/widgets/confirm_sheet.dart';
import '../../features/community/presentation/community_routes.dart';
import '../../features/community/data/community_repository.dart' show CommunityRepository;
import '../../features/community/presentation/bloc/community_cubits.dart';
import '../../features/community/presentation/widgets/business_association_bar.dart';
import '../../features/company/presentation/company_routes.dart';
import '../../features/membership/presentation/membership_routes.dart';
import '../../features/networking/presentation/networking_routes.dart';
import '../../features/notification/presentation/notification_pages.dart';
import '../../features/notification/presentation/notification_routes.dart';
import '../../features/payment/presentation/payment_routes.dart';
import '../../features/support/presentation/support_pages.dart' show supportPath;
import '../../features/account/presentation/account_route_paths.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

export '../../features/home/presentation/pages/business_home_page.dart';

/// Routes of the BUSINESS_OWNER application (the only role the mobile app serves).
abstract final class BusinessRoutePaths {
  static const home = '/home';
  static const account = AccountRoutePaths.account;
  static const notifications = notificationsPath;
  static const assistant = '/networking/ai-assistant';

  static const all = {home, account, notifications};
}

typedef BusinessNavItem = ({String path, String label});
typedef BusinessNavGroup = ({
  String label,
  IconData icon,
  IconData activeIcon,
  List<BusinessNavItem> items,
});

/// Five groups, each opening its first page; groups with several pages show them as pills.
const List<BusinessNavGroup> businessNavigation = [
  (
    label: 'Trang chủ',
    icon: Icons.home_outlined,
    activeIcon: Icons.home_rounded,
    items: [(path: BusinessRoutePaths.home, label: 'Trang chủ')],
  ),
  (
    label: 'Doanh nghiệp',
    icon: Icons.business_outlined,
    activeIcon: Icons.business_rounded,
    items: [(path: companyPath, label: 'Doanh nghiệp')],
  ),
  (
    label: 'Hiệp hội',
    icon: Icons.groups_outlined,
    activeIcon: Icons.groups_rounded,
    items: [
      (path: membershipsPath, label: 'Đã tham gia'),
      (path: applicationsPath, label: 'Yêu cầu đã gửi'),
      (path: invitationsPath, label: 'Lời mời'),
    ],
  ),
  (
    label: 'Cộng đồng',
    icon: Icons.forum_outlined,
    activeIcon: Icons.forum_rounded,
    items: [
      (path: communityPath, label: 'Tổng quan'),
      (path: communityNewsPath, label: 'Tin tức'),
      (path: communitySurveysPath, label: 'Khảo sát'),
      (path: communityVotingPath, label: 'Biểu quyết'),
      (path: communityEventsPath, label: 'Sự kiện'),
    ],
  ),
  (
    label: 'Giao thương',
    icon: Icons.work_outline_rounded,
    activeIcon: Icons.work_rounded,
    items: [
      (path: networkingNeedsPath, label: 'Bài đăng'),
      (path: networkingRecommendationsPath, label: 'Gợi ý đối tác'),
      (path: networkingConnectionsPath, label: 'Kết nối'),
      (path: networkingCompaniesPath, label: 'Danh bạ'),
      (path: networkingMeetingsPath, label: 'Lịch hẹn'),
      (path: networkingCardsPath, label: 'Danh thiếp'),
      (path: BusinessRoutePaths.assistant, label: 'Trợ lý AI'),
    ],
  ),
];

/// Pages reached from the account menu or the bell, with their header eyebrow.
const _menuPages = {
  BusinessRoutePaths.account: 'Cá nhân',
  paymentsPath: 'Thanh toán',
  supportPath: 'Hỗ trợ',
  BusinessRoutePaths.notifications: 'Thông báo',
};

/// B2B post pages that belong to the "Bài đăng" pill.
const _postPages = {
  networkingPath,
  networkingMyPostsPath,
  networkingSavedPostsPath,
  networkingRecommendedPostsPath,
};

int _groupOf(String location) {
  if (location == communityPath || location.startsWith('$communityPath/')) return 3;
  if (location == networkingPath || location.startsWith('$networkingPath/')) return 4;
  if (location == membershipsPath || location.startsWith('$membershipsPath/')) return 2;
  if (location == companyPath || location.startsWith('$companyPath/')) return 1;
  if (location == BusinessRoutePaths.home) return 0;
  return -1;
}

/// A top-level page of a group or of the account menu (not a detail page with a back button).
bool isShellRoot(String location) =>
    _menuPages.containsKey(location) ||
    _postPages.contains(location) ||
    businessNavigation.any((g) => g.items.any((i) => i.path == location));

/// Where the current page sits in the Business navigation; read by [businessAppBar].
class ShellScope extends InheritedWidget {
  const ShellScope({super.key, required this.location, required super.child});
  final String location;

  int get group => _groupOf(location);
  bool get root => isShellRoot(location);

  static ShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellScope>();

  @override
  bool updateShouldNotify(ShellScope oldWidget) => oldWidget.location != location;
}

const _titleRowHeight = 64.0;
const _associationHeight = 70.0;
const _pillsHeight = 54.0;

/// The header of a top-level Business page: gold eyebrow, large title, the page's own actions,
/// notifications and the account menu, then the association in view and the group's pills.
/// Outside the shell, or on a detail page, the page's [appBar] is returned unchanged, so every
/// action and behaviour of the page stays as it was.
PreferredSizeWidget businessAppBar(BuildContext context, AppBar appBar) {
  final scope = ShellScope.maybeOf(context);
  if (scope == null || !scope.root) return appBar;
  final location = scope.location;
  final group = scope.group;
  final pills = group >= 0 ? businessNavigation[group].items : const <BusinessNavItem>[];
  final showPills = pills.length > 1;
  final showAssociation = group == 3 || group == 4;
  final eyebrow = _menuPages[location] ?? (group >= 0 ? businessNavigation[group].label : '');
  final height =
      8 +
      _titleRowHeight +
      (showAssociation ? _associationHeight : 0) +
      (showPills ? _pillsHeight : 0) +
      8;
  return PreferredSize(
    preferredSize: Size.fromHeight(height),
    child: _BusinessHeader(
      eyebrow: eyebrow,
      title: appBar.title,
      leading: appBar.leading,
      actions: appBar.actions ?? const [],
      location: location,
      pills: showPills ? pills : const [],
      showAssociation: showAssociation,
    ),
  );
}

class _BusinessHeader extends StatelessWidget {
  const _BusinessHeader({
    required this.eyebrow,
    required this.title,
    required this.leading,
    required this.actions,
    required this.location,
    required this.pills,
    required this.showAssociation,
  });

  final String eyebrow;
  final Widget? title;
  final Widget? leading;
  final List<Widget> actions;
  final String location;
  final List<BusinessNavItem> pills;
  final bool showAssociation;

  bool _active(BusinessNavItem item) =>
      item.path == location || (item.path == networkingNeedsPath && _postPages.contains(location));

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return ColoredBox(
      color: AppColors.scaffold,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: _titleRowHeight,
                child: Padding(
                  padding: const EdgeInsets.only(left: 20, right: 12),
                  child: Row(
                    children: [
                      if (leading != null || canPop) ...[
                        leading ?? const HeaderFrame(child: BackButton()),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (eyebrow.isNotEmpty)
                              Text(eyebrow.toUpperCase(), style: AppTypography.eyebrow),
                            if (title != null)
                              DefaultTextStyle(
                                style: AppTypography.titleLarge,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                // Long titles shrink to fit rather than being cut off.
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Semantics(header: true, child: title!),
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconTheme(
                        data: const IconThemeData(color: AppColors.textPrimary),
                        child: Row(mainAxisSize: MainAxisSize.min, children: actions),
                      ),
                      const SizedBox(width: 4),
                      const HeaderFrame(child: NotificationBellButton()),
                      const SizedBox(width: 8),
                      const AccountMenuButton(),
                    ],
                  ),
                ),
              ),
              if (showAssociation)
                SizedBox(
                  height: _associationHeight,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                    child: BusinessAssociationBar(location: location),
                  ),
                ),
              if (pills.isNotEmpty)
                SizedBox(
                  height: _pillsHeight,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
                    itemCount: pills.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, i) =>
                        _GroupPill(item: pills[i], active: _active(pills[i])),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupPill extends StatefulWidget {
  const _GroupPill({required this.item, required this.active});
  final BusinessNavItem item;
  final bool active;
  @override
  State<_GroupPill> createState() => _GroupPillState();
}

class _GroupPillState extends State<_GroupPill> {
  @override
  void initState() {
    super.initState();
    // Keeps the active pill on screen when the row is wider than the phone.
    if (widget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Scrollable.ensureVisible(context, alignment: 0.5);
      });
    }
  }

  @override
  Widget build(BuildContext context) => Semantics(
    selected: widget.active,
    button: true,
    child: Material(
      color: widget.active ? AppColors.primary : AppColors.surface,
      shape: StadiumBorder(
        side: BorderSide(color: widget.active ? AppColors.primary : AppColors.borderStrong),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: widget.active ? null : () => context.go(widget.item.path),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Center(
            child: Text(
              widget.item.label,
              style: AppTypography.caption.copyWith(
                fontSize: 13,
                fontWeight: widget.active ? FontWeight.w600 : FontWeight.w500,
                color: widget.active ? AppColors.onPrimary : AppColors.textStrong,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// 44px rounded frame for header icon buttons; [onDark] for the navy hero.
class HeaderFrame extends StatelessWidget {
  const HeaderFrame({super.key, required this.child, this.onDark = false});
  final Widget child;
  final bool onDark;

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: onDark ? const Color(0x14FFFFFF) : AppColors.surface,
      borderRadius: AppRadius.lg,
      border: onDark ? null : Border.all(color: AppColors.border),
    ),
    child: Theme(
      data: Theme.of(context).copyWith(
        iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(
            foregroundColor: onDark ? AppColors.textInverse : AppColors.textPrimary,
            minimumSize: const Size(44, 44),
            padding: EdgeInsets.zero,
          ),
        ),
        iconTheme: IconThemeData(color: onDark ? AppColors.textInverse : AppColors.textPrimary),
      ),
      child: Center(child: child),
    ),
  );
}

enum _AccountAction { account, payments, support, logout }

/// Avatar opening the account menu: account, payments, support, sign out.
class AccountMenuButton extends StatelessWidget {
  const AccountMenuButton({super.key, this.onDark = false});
  final bool onDark;

  static String _initials(String? name) {
    final parts = (name ?? '').trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'BC';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final account = context.select((AuthBloc bloc) => bloc.state.account);
    return PopupMenuButton<_AccountAction>(
      tooltip: 'Menu người dùng',
      position: PopupMenuPosition.under,
      offset: const Offset(0, AppSpacing.s2),
      onSelected: (action) async {
        switch (action) {
          case _AccountAction.account:
            context.go(BusinessRoutePaths.account);
          case _AccountAction.payments:
            context.go(paymentsPath);
          case _AccountAction.support:
            context.go(supportPath);
          case _AccountAction.logout:
            final bloc = context.read<AuthBloc>();
            if (await showConfirmSheet(
              context,
              title: 'Đăng xuất?',
              message: 'Bạn sẽ cần đăng nhập lại để tiếp tục sử dụng BizConnect trên thiết bị này.',
              confirmLabel: 'Đăng xuất',
            )) {
              bloc.add(const AuthLogoutRequested());
            }
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem<_AccountAction>(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(account?.displayName ?? 'Tài khoản', style: AppTypography.bodySemiBold),
              if (account != null)
                Text(account.email, style: AppTypography.caption, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
        const PopupMenuDivider(),
        _entry(_AccountAction.account, Icons.person_outline_rounded, 'Tài khoản'),
        _entry(_AccountAction.payments, Icons.receipt_long_outlined, 'Thanh toán'),
        _entry(_AccountAction.support, Icons.support_agent_outlined, 'Hỗ trợ'),
        const PopupMenuDivider(),
        _entry(_AccountAction.logout, Icons.logout_rounded, 'Đăng xuất', danger: true),
      ],
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: onDark ? AppColors.inverseRaised : AppColors.primary,
          border: Border.all(
            color: onDark ? AppColors.accent.withValues(alpha: 0.7) : AppColors.primary,
            width: 1.5,
          ),
        ),
        child: Text(
          _initials(account?.displayName),
          style: AppTypography.bodySemiBold.copyWith(
            color: AppColors.textInverse,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

PopupMenuItem<_AccountAction> _entry(
  _AccountAction action,
  IconData icon,
  String label, {
  bool danger = false,
}) {
  final color = danger ? AppColors.dangerAction : AppColors.textPrimary;
  return PopupMenuItem<_AccountAction>(
    value: action,
    height: 52,
    child: Row(
      children: [
        Icon(icon, size: 21, color: danger ? color : AppColors.primaryDeep),
        const SizedBox(width: 14),
        Text(label, style: AppTypography.bodySemiBold.copyWith(color: color)),
      ],
    ),
  );
}

/// Authenticated Business Owner shell.
class BusinessShell extends StatelessWidget {
  const BusinessShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // `/account` is also opened by Web-only / unresolved accounts: they get no business navigation.
    final isBusinessOwner = context.select(
      (AuthBloc bloc) =>
          bloc.state.access is ResolvedAccess &&
          (bloc.state.access! as ResolvedAccess).role == SystemRole.businessOwner,
    );
    if (!isBusinessOwner) return child;
    final state = context.read<AuthBloc>().state;
    final access = state.access as ResolvedAccess;
    final companyId = access.scopeId ?? '';
    return RepositoryProvider.value(
      value: NetworkingIdentity(companyId: companyId, accountId: state.account?.id),
      child: BlocProvider(
        key: ValueKey('${state.account?.id}:$companyId'),
        create: (_) => CommunityScopeCubit(context.read<CommunityRepository>(), companyId)..load(),
        child: ShellScope(
          location: location,
          child: _BusinessShellContent(location: location, child: child),
        ),
      ),
    );
  }
}

class _BusinessShellContent extends StatelessWidget {
  const _BusinessShellContent({required this.location, required this.child});
  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: AppColors.scaffold,
      body: child,
      bottomNavigationBar: keyboard ? null : _BottomNavigation(selected: _groupOf(location)),
    );
  }
}

/// Bottom bar with the five groups. Account-menu pages select no group.
class _BottomNavigation extends StatelessWidget {
  const _BottomNavigation({required this.selected});
  final int selected;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.surface,
      border: Border(top: BorderSide(color: AppColors.border)),
    ),
    child: SafeArea(
      top: false,
      child: SizedBox(
        height: 66,
        child: Row(
          children: [
            for (var i = 0; i < businessNavigation.length; i++)
              Expanded(
                child: _BottomItem(
                  group: businessNavigation[i],
                  active: i == selected,
                  onTap: () => context.go(businessNavigation[i].items.first.path),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _BottomItem extends StatelessWidget {
  const _BottomItem({required this.group, required this.active, required this.onTap});
  final BusinessNavGroup group;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.textPrimary : AppColors.textMuted;
    return Semantics(
      selected: active,
      button: true,
      label: group.label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        containedInkWell: true,
        highlightShape: BoxShape.rectangle,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: active ? 54 : 40,
              height: 30,
              decoration: BoxDecoration(
                color: active ? AppColors.primarySubtle : Colors.transparent,
                borderRadius: AppRadius.pill,
              ),
              child: Icon(active ? group.activeIcon : group.icon, size: 22, color: color),
            ),
            const SizedBox(height: 3),
            Text(
              group.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
