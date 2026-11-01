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
    label: 'Hiệp hội & gói',
    icon: Icons.groups_outlined,
    activeIcon: Icons.groups_rounded,
    // The same three tabs as the "Hiệp hội & gói" page on BizConnect Web.
    items: [
      (path: membershipsPath, label: 'Hiệp hội đã tham gia'),
      (path: applicationsPath, label: 'Yêu cầu đã gửi'),
      (path: invitationsPath, label: 'Lời mời nhận được'),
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
    // As on BizConnect Web; partner suggestions open from the posts page, the directory and the
    // business card from the connections page and the account page.
    items: [
      (path: networkingPath, label: 'Tổng quan'),
      (path: networkingNeedsPath, label: 'Bài đăng B2B'),
      (path: networkingConnectionsPath, label: 'Kết nối'),
      (path: networkingMeetingsPath, label: 'Lịch hẹn'),
      (path: BusinessRoutePaths.assistant, label: 'Trợ lý AI'),
    ],
  ),
];

/// Pages reached from the account menu or the bell.
const _menuPages = {
  BusinessRoutePaths.account,
  paymentsPath,
  supportPath,
  BusinessRoutePaths.notifications,
};

/// B2B post pages that belong to the "Bài đăng B2B" pill.
const _postPages = {
  networkingMyPostsPath,
  networkingRecommendedPostsPath,
  networkingRecommendationsPath,
};

/// Pages that belong to the "Kết nối" pill (Web marks "Kết nối" active for the directory too).
const _connectionPages = {networkingCompaniesPath, networkingCardsPath};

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
    _menuPages.contains(location) ||
    _postPages.contains(location) ||
    _connectionPages.contains(location) ||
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

/// One native toolbar. Section navigation and association switching open on demand.
PreferredSizeWidget businessAppBar(BuildContext context, AppBar appBar) {
  final scope = ShellScope.maybeOf(context);
  if (scope == null || !scope.root) return appBar;
  final group = scope.group;
  final sections = group >= 0 ? businessNavigation[group].items : const <BusinessNavItem>[];
  final actions = appBar.actions ?? const <Widget>[];
  final canUseMenu =
      actions.isNotEmpty && actions.every((a) => a is ButtonStyleButton || a is IconButton);
  return AppBar(
    title: sections.length > 1 && group != 2
        ? _SectionMenu(title: appBar.title, location: scope.location, group: group, items: sections)
        : appBar.title,
    titleTextStyle: AppTypography.titleMedium.copyWith(fontSize: 20),
    toolbarHeight: 56,
    leading: appBar.leading == null ? null : Center(child: HeaderFrame(child: appBar.leading!)),
    automaticallyImplyLeading: appBar.automaticallyImplyLeading,
    actions: [
      if (canUseMenu && actions.any((a) => a is ButtonStyleButton))
        _HeaderActions(actions: actions)
      else
        ...actions,
      const AccountMenuButton(),
      const SizedBox(width: 8),
    ],
    bottom: appBar.bottom == null
        ? null
        : PreferredSize(
            preferredSize: Size.fromHeight(
              appBar.bottom!.preferredSize.height +
                  (MediaQuery.textScalerOf(context).scale(14) - 14).clamp(0, double.infinity) * 2,
            ),
            child: appBar.bottom!,
          ),
  );
}

class _HeaderActions extends StatelessWidget {
  const _HeaderActions({required this.actions});
  final List<Widget> actions;
  VoidCallback? callback(Widget widget) =>
      widget is IconButton ? widget.onPressed : (widget as ButtonStyleButton).onPressed;
  String label(Widget widget) {
    if (widget is IconButton) return widget.tooltip ?? 'Thao tác';
    final child = (widget as ButtonStyleButton).child;
    return child is Text ? child.data ?? child.semanticsLabel ?? 'Thao tác' : 'Thao tác';
  }

  @override
  Widget build(BuildContext context) => PopupMenuButton<int>(
    tooltip: 'Thao tác trang',
    icon: const Icon(Icons.more_horiz),
    onSelected: (index) => callback(actions[index])?.call(),
    itemBuilder: (_) => [
      for (var i = 0; i < actions.length; i++)
        PopupMenuItem(
          value: i,
          enabled: callback(actions[i]) != null,
          child: Text(label(actions[i])),
        ),
    ],
  );
}

class _SectionMenu extends StatelessWidget {
  const _SectionMenu({
    required this.title,
    required this.location,
    required this.group,
    required this.items,
  });
  final Widget? title;
  final String location;
  final int group;
  final List<BusinessNavItem> items;
  bool active(BusinessNavItem item) =>
      item.path == location ||
      (item.path == networkingNeedsPath && _postPages.contains(location)) ||
      (item.path == networkingConnectionsPath && _connectionPages.contains(location));
  Future<void> open(BuildContext context) async {
    CommunityScopeCubit? associations;
    if (group == 3 || group == 4) {
      try {
        associations = context.read<CommunityScopeCubit>();
      } on ProviderNotFoundException {
        associations = null;
      }
    }
    final selected = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(businessNavigation[group].label, style: AppTypography.titleMedium),
              const SizedBox(height: 16),
              if (associations != null) ...[
                BlocProvider.value(
                  value: associations,
                  child: BusinessAssociationBar(location: location),
                ),
                const SizedBox(height: 16),
              ],
              for (final item in items)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  title: Text(item.label),
                  selected: active(item),
                  selectedTileColor: AppColors.primarySubtle,
                  trailing: active(item)
                      ? Icon(Icons.check, size: 18, color: AppColors.primary)
                      : null,
                  onTap: () => Navigator.of(sheet).pop(item.path),
                ),
            ],
          ),
        ),
      ),
    );
    if (selected != null && selected != location && context.mounted) context.go(selected);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Danh mục ${businessNavigation[group].label}',
    child: InkWell(
      onTap: () => open(context),
      borderRadius: AppRadius.md,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: DefaultTextStyle(
                style: AppTypography.titleMedium.copyWith(fontSize: 20),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                child: title ?? Text(businessNavigation[group].label),
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.keyboard_arrow_down, size: 18, color: AppColors.textSecondary),
          ],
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
    width: AppSpacing.minTouchTarget,
    height: AppSpacing.minTouchTarget,
    decoration: const BoxDecoration(color: Colors.transparent, borderRadius: AppRadius.lg),
    child: Theme(
      data: Theme.of(context).copyWith(
        iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(
            foregroundColor: onDark ? AppColors.textInverse : AppColors.textPrimary,
            minimumSize: const Size(AppSpacing.minTouchTarget, AppSpacing.minTouchTarget),
            padding: EdgeInsets.zero,
          ),
        ),
        iconTheme: IconThemeData(color: onDark ? AppColors.textInverse : AppColors.textPrimary),
      ),
      child: Center(child: child),
    ),
  );
}

enum _AccountAction { account, notifications, payments, support, logout }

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
          case _AccountAction.notifications:
            context.go(BusinessRoutePaths.notifications);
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
        _entry(_AccountAction.notifications, Icons.notifications_none, 'Thông báo'),
        _entry(_AccountAction.payments, Icons.receipt_long_outlined, 'Thanh toán'),
        _entry(_AccountAction.support, Icons.support_agent_outlined, 'Hỗ trợ'),
        const PopupMenuDivider(),
        _entry(_AccountAction.logout, Icons.logout_rounded, 'Đăng xuất', danger: true),
      ],
      child: SizedBox(
        width: AppSpacing.minTouchTarget,
        height: AppSpacing.minTouchTarget,
        child: Center(
          child: Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: onDark ? AppColors.inverseRaised : AppColors.primarySubtle,
            ),
            child: Text(
              _initials(account?.displayName),
              style: AppTypography.bodySemiBold.copyWith(
                color: onDark ? AppColors.textInverse : AppColors.primaryDeep,
                fontWeight: FontWeight.w600,
              ),
            ),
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
    child: Text(label, style: AppTypography.bodyLarge.copyWith(color: color)),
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
    final delegate = GoRouter.of(context).routerDelegate;
    return ListenableBuilder(
      listenable: delegate,
      builder: (context, _) {
        final configuration = delegate.currentConfiguration;
        final leaf = configuration.lastOrNull;
        // A push keeps the base URI in the outer match list. Read the pushed
        // match's own URI so menu pages never inherit the underlying group's tabs.
        final visibleLocation = leaf is ImperativeRouteMatch
            ? leaf.matches.uri.path
            : configuration.isEmpty
            ? location
            : configuration.uri.path;
        return RepositoryProvider.value(
          value: NetworkingIdentity(companyId: companyId, accountId: state.account?.id),
          child: BlocProvider(
            key: ValueKey('${state.account?.id}:$companyId'),
            create: (_) =>
                CommunityScopeCubit(context.read<CommunityRepository>(), companyId)..load(),
            child: ShellScope(
              location: visibleLocation,
              child: _BusinessShellContent(location: visibleLocation, child: child),
            ),
          ),
        );
      },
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
      bottomNavigationBar: keyboard || location == BusinessRoutePaths.assistant
          ? null
          : _BottomNavigation(selected: _groupOf(location)),
    );
  }
}

/// Bottom bar with the five groups. Account-menu pages select no group.
class _BottomNavigation extends StatelessWidget {
  const _BottomNavigation({required this.selected});
  final int selected;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border(top: BorderSide(color: AppColors.border)),
    ),
    child: SafeArea(
      top: false,
      child: SizedBox(
        height:
            72 + (MediaQuery.textScalerOf(context).scale(12) - 12).clamp(0, double.infinity) * 3,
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

/// One group of the bottom bar; the active one gets a saffron mark on its top edge.
class _BottomItem extends StatelessWidget {
  const _BottomItem({required this.group, required this.active, required this.onTap});
  final BusinessNavGroup group;
  final bool active;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.primaryDeep : AppColors.textMuted;
    return Semantics(
      selected: active,
      button: true,
      label: group.label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        containedInkWell: true,
        highlightShape: BoxShape.rectangle,
        child: Stack(
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: Container(width: active ? 32 : 0, height: 2, color: AppColors.accent),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(group.icon, size: 20, color: color),
                    const SizedBox(height: 8),
                    Text(
                      group.label,
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        fontSize: 12,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
