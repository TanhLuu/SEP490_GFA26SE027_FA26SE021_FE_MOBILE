import '../../core/widgets/app_ui.dart';
import '../../features/notification/presentation/notification_pages.dart';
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
      (path: communityNoticesPath, label: 'Thông báo'),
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

const _titleRowHeight = 60.0;
const _associationHeight = AppSpacing.minTouchTarget;
const _tabsHeight = 48.0;
const _segmentsHeight = 60.0;

/// The header of a top-level Business page: large display title, the page's own actions,
/// notifications and the account menu; under it the association in view (one line) and the
/// group's sections as underlined tabs (a segmented control for "Hiệp hội & gói").
/// Outside the shell, or on a detail page, the page's [appBar] is returned unchanged, so every
/// action and behaviour of the page stays as it was.
PreferredSizeWidget businessAppBar(BuildContext context, AppBar appBar) {
  final scope = ShellScope.maybeOf(context);
  if (scope == null || !scope.root) return appBar;
  final location = scope.location;
  final group = scope.group;
  final pills = group >= 0 ? businessNavigation[group].items : const <BusinessNavItem>[];
  final showPills = pills.length > 1;
  final segmented = group == 2;
  final textExtra = (MediaQuery.textScalerOf(context).scale(14) - 14).clamp(0.0, double.infinity);
  final segmentsHeight = segmented
      ? _membershipSegmentsHeight(context, pills)
      : _segmentsHeight + textExtra * 3;
  final bottomHeight = appBar.bottom == null
      ? 0.0
      : appBar.bottom!.preferredSize.height + 4 + textExtra * 2;
  final showAssociation = group == 3 || group == 4;
  final height =
      8 +
      _titleRowHeight +
      (showAssociation ? _associationHeight : 0) +
      (showPills ? (segmented ? segmentsHeight : _tabsHeight) : 0) +
      (showPills ? 0 : 8);
  final header = _BusinessHeader(
    // With section tabs the tab names the page, so the header names the group.
    title: showPills ? Text(businessNavigation[group].label) : appBar.title,
    leading: appBar.leading,
    actions:
        (appBar.actions ?? const <Widget>[]).any((a) => a is ButtonStyleButton) &&
            (appBar.actions ?? const <Widget>[]).every(
              (a) => a is ButtonStyleButton || a is IconButton,
            )
        ? [_HeaderActions(actions: appBar.actions!)]
        : appBar.actions ?? const [],
    location: location,
    pills: showPills ? pills : const [],
    segmented: segmented,
    segmentsHeight: segmentsHeight,
    showAssociation: showAssociation,
  );
  return PreferredSize(
    key: const ValueKey('business-header'),
    preferredSize: Size.fromHeight(height + bottomHeight),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        header,
        if (appBar.bottom != null) SizedBox(height: bottomHeight, child: appBar.bottom),
      ],
    ),
  );
}

/// The membership labels can wrap when the screen is narrow or text is enlarged.
/// Match SegmentedChoice padding so the app bar reserves the full painted height.
double _membershipSegmentsHeight(BuildContext context, List<BusinessNavItem> items) {
  var height = _segmentsHeight;
  final width = ((MediaQuery.sizeOf(context).width - 40 - 8) / items.length - 12).clamp(
    1.0,
    double.infinity,
  );
  for (final item in items) {
    final label = TextPainter(
      text: TextSpan(
        text: _shortLabel(item.label),
        style: AppTypography.bodySemiBold.copyWith(fontSize: 13.5, fontWeight: FontWeight.w700),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: width);
    final needed = label.height + 32;
    if (needed > height) height = needed;
    label.dispose();
  }
  return height.ceilToDouble();
}

class _BusinessHeader extends StatelessWidget {
  const _BusinessHeader({
    required this.title,
    required this.leading,
    required this.actions,
    required this.location,
    required this.pills,
    required this.segmented,
    required this.segmentsHeight,
    required this.showAssociation,
  });

  final Widget? title;
  final Widget? leading;
  final List<Widget> actions;
  final String location;
  final List<BusinessNavItem> pills;
  final bool segmented;
  final double segmentsHeight;
  final bool showAssociation;

  bool _active(BusinessNavItem item) =>
      item.path == location ||
      (item.path == networkingNeedsPath && _postPages.contains(location)) ||
      (item.path == networkingConnectionsPath && _connectionPages.contains(location));

  @override
  Widget build(BuildContext context) {
    // The page's own route decides; a sheet or dialog opened above it must not add a Back button.
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    return ColoredBox(
      color: AppColors.scaffold,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.only(top: 8, bottom: pills.isEmpty ? 8 : 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: _titleRowHeight,
                child: Padding(
                  padding: const EdgeInsets.only(left: 20, right: 16),
                  child: Row(
                    children: [
                      if (leading != null || canPop) ...[
                        leading ?? const HeaderFrame(child: BackButton()),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: title == null
                              ? const SizedBox.shrink()
                              : DefaultTextStyle(
                                  style: AppTypography.screenTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  // Long titles shrink to fit rather than being cut off.
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Semantics(header: true, child: title!),
                                  ),
                                ),
                        ),
                      ),
                      IconTheme(
                        data: IconThemeData(color: AppColors.textPrimary),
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
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: BusinessAssociationBar(location: location, compact: true),
                    ),
                  ),
                ),
              if (pills.isNotEmpty && segmented)
                SizedBox(
                  height: segmentsHeight,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                    child: SegmentedChoice<String>(
                      options: [for (final item in pills) (item.path, _shortLabel(item.label))],
                      selected: pills.firstWhere(_active, orElse: () => pills.first).path,
                      onChanged: context.go,
                    ),
                  ),
                ),
              if (pills.isNotEmpty && !segmented)
                SizedBox(
                  height: _tabsHeight,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: AppColors.border)),
                    ),
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: pills.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 22),
                      itemBuilder: (context, i) =>
                          _GroupTab(item: pills[i], active: _active(pills[i])),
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

/// Segment labels of "Hiệp hội & gói" are shortened to fit three across a phone.
String _shortLabel(String label) => switch (label) {
  'Hiệp hội đã tham gia' => 'Đã tham gia',
  'Lời mời nhận được' => 'Lời mời',
  _ => label,
};

class _GroupTab extends StatefulWidget {
  const _GroupTab({required this.item, required this.active});
  final BusinessNavItem item;
  final bool active;
  @override
  State<_GroupTab> createState() => _GroupTabState();
}

class _GroupTabState extends State<_GroupTab> {
  @override
  void initState() {
    super.initState();
    // Keeps the active tab on screen when the row is wider than the phone.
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
    child: InkWell(
      onTap: widget.active ? null : () => context.go(widget.item.path),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: widget.active ? AppColors.primary : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Text(
          widget.item.label,
          style: AppTypography.bodySemiBold.copyWith(
            fontSize: 14,
            fontWeight: widget.active ? FontWeight.w700 : FontWeight.w500,
            color: widget.active ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    ),
  );
}

/// 44px rounded frame for header icon buttons; [onDark] for the navy hero.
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
    clipBehavior: Clip.antiAlias,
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

class HeaderFrame extends StatelessWidget {
  const HeaderFrame({super.key, required this.child, this.onDark = false});
  final Widget child;
  final bool onDark;

  @override
  Widget build(BuildContext context) => Container(
    width: AppSpacing.minTouchTarget,
    height: AppSpacing.minTouchTarget,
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
      clipBehavior: Clip.antiAlias,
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
      bottomNavigationBar: keyboard
          ? null
          : _BottomNavigation(
              key: const ValueKey('business-bottom-navigation'),
              selected: _groupOf(location),
            ),
    );
  }
}

/// Bottom bar with the five groups. Account-menu pages select no group.
class _BottomNavigation extends StatelessWidget {
  const _BottomNavigation({super.key, required this.selected});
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
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                width: active ? 34 : 0,
                height: 3,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(3)),
                ),
              ),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: Duration(
                        milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 220,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s4,
                        vertical: AppSpacing.s1,
                      ),
                      decoration: BoxDecoration(
                        color: active ? AppColors.primarySubtle : Colors.transparent,
                        borderRadius: AppRadius.pill,
                      ),
                      child: AnimatedSwitcher(
                        duration: Duration(
                          milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 260,
                        ),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeIn,
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: ScaleTransition(
                            scale: Tween<double>(begin: .72, end: 1).animate(
                              CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
                            ),
                            child: child,
                          ),
                        ),
                        child: Icon(
                          active ? group.activeIcon : group.icon,
                          key: ValueKey(active),
                          size: 23,
                          color: color,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Long group names ("Hiệp hội & gói") shrink rather than being cut.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        group.label,
                        maxLines: 1,
                        style: AppTypography.caption.copyWith(
                          fontSize: 11,
                          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                          color: color,
                        ),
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
