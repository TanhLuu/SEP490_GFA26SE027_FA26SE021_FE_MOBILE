import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/community/presentation/community_routes.dart';

import '../../features/community/presentation/bloc/community_blocs.dart';

import '../../features/company/presentation/company_routes.dart';
import '../../features/community/domain/community_models.dart' show CommunityAssociation;

import '../../features/membership/presentation/membership_routes.dart';

import '../../features/networking/presentation/networking_routes.dart';

import '../../features/payment/presentation/payment_routes.dart';
import '../../features/support/presentation/support_routes.dart' show supportPath;

import '../theme/app_spacing.dart';

import 'business_route_paths.dart';
import 'shell_scope.dart';
import 'business_shell_header.dart';
import 'header_frame.dart';
import 'business_shell_header_actions.dart';
import 'business_shell_association_header.dart';

typedef BusinessNavItem = ({String path, String label});

typedef BusinessNavGroup = ({
  String label,
  IconData icon,
  IconData activeIcon,
  List<BusinessNavItem> items,
});

/// Five header groups, each opening its first page; groups with several pages show them as pills.
/// The bottom bar shows them as four tabs ([businessTabs]).
const List<BusinessNavGroup> businessNavigation = [
  (
    label: 'Hôm nay',
    icon: Icons.today_outlined,
    activeIcon: Icons.today_rounded,
    items: [(path: BusinessRoutePaths.home, label: 'Hôm nay')],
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
    // Requests sent and invitations open from the association list ([subPageParents]).
    items: [(path: membershipsPath, label: 'Hiệp hội')],
  ),
  (
    label: 'Không gian hiệp hội',
    icon: Icons.forum_outlined,
    activeIcon: Icons.forum_rounded,
    // The segmented control of the association space; news and notices sit under "Bản tin".
    items: [
      (path: communityPath, label: 'Bản tin'),
      (path: communityEventsPath, label: 'Sự kiện'),
      (path: communityVotingPath, label: 'Biểu quyết'),
      (path: communitySurveysPath, label: 'Khảo sát'),
    ],
  ),
  (
    label: 'Thị trường',
    icon: Icons.swap_horiz_rounded,
    activeIcon: Icons.swap_horiz_rounded,
    // Posts, connections, meetings and the assistant open from the market page ([subPageParents]).
    items: [(path: networkingPath, label: 'Thị trường')],
  ),
];

typedef BusinessTab = ({String label, IconData icon, IconData activeIcon, List<int> groups});

/// The four tabs of the bottom bar (design D), each made of one or more header groups:
/// "Hiệp hội" holds the association memberships and the community of those associations.
const List<BusinessTab> businessTabs = [
  (label: 'Hôm nay', icon: Icons.today_outlined, activeIcon: Icons.today_rounded, groups: [0]),
  (
    label: 'Hiệp hội',
    icon: Icons.grid_view_outlined,
    activeIcon: Icons.grid_view_rounded,
    groups: [2, 3],
  ),
  (
    label: 'Thị trường',
    icon: Icons.swap_horiz_rounded,
    activeIcon: Icons.swap_horiz_rounded,
    groups: [4],
  ),
  (
    label: 'Doanh nghiệp',
    icon: Icons.business_outlined,
    activeIcon: Icons.business_rounded,
    groups: [1],
  ),
];

int businessShellTabOf(int group) => businessTabs.indexWhere((tab) => tab.groups.contains(group));

/// Pages reached from the account menu or the bell.
const businessShellMenuPages = {
  BusinessRoutePaths.account,
  paymentsPath,
  supportPath,
  BusinessRoutePaths.notifications,
};

/// Pages one level under a tab: the large title of the page with a Back button to that tab.
const Map<String, String> subPageParents = {
  applicationsPath: membershipsPath,
  invitationsPath: membershipsPath,
  networkingNeedsPath: networkingPath,
  networkingMyPostsPath: networkingPath,
  networkingRecommendedPostsPath: networkingPath,
  networkingRecommendationsPath: networkingPath,
  networkingConnectionsPath: networkingPath,
  networkingCompaniesPath: networkingPath,
  // Business cards (share / scan) open from the Doanh nghiệp tab.
  networkingCardsPath: companyPath,
  networkingMeetingsPath: networkingPath,
  networkingIntroductionsPath: networkingPath,
  BusinessRoutePaths.assistant: networkingPath,
  BusinessRoutePaths.homeNotices: BusinessRoutePaths.home,
};

/// News and notices of the association space, under its "Bản tin" segment.
const businessShellBulletinPages = {communityNewsPath, communityNoticesPath};

int businessShellGroupOf(String location) {
  if (location == communityPath || location.startsWith('$communityPath/')) return 3;
  if (location == networkingCardsPath || location.startsWith('$networkingCardsPath/')) return 1;
  if (location == networkingPath || location.startsWith('$networkingPath/')) return 4;
  if (location == membershipsPath || location.startsWith('$membershipsPath/')) return 2;
  if (location == companyPath || location.startsWith('$companyPath/')) return 1;
  // Account, payments and support open from the Doanh nghiệp tab.
  if (location == BusinessRoutePaths.account ||
      location == paymentsPath ||
      location.startsWith('$paymentsPath/') ||
      location == supportPath ||
      location.startsWith('$supportPath/')) {
    return 1;
  }
  if (location == BusinessRoutePaths.home || location.startsWith('${BusinessRoutePaths.home}/')) {
    return 0;
  }
  return -1;
}

/// A top-level page of a group or of the account menu (not a detail page with a back button).
bool isShellRoot(String location) =>
    businessShellMenuPages.contains(location) ||
    subPageParents.containsKey(location) ||
    businessShellBulletinPages.contains(location) ||
    businessNavigation.any((g) => g.items.any((i) => i.path == location));

const businessShellTitleRowHeight = 48.0;

const businessShellAssociationHeight = AppSpacing.minTouchTarget;

const businessShellTabsHeight = 48.0;

/// The header of a top-level Business page: large display title, the page's own actions,
/// notifications and the account menu; under it the association in view (one line) and the
/// group's sections as underlined tabs; a sub-page gets a Back button to its tab instead.
/// Outside the shell, or on a detail page, the page's [appBar] is returned unchanged, so every
/// action and behaviour of the page stays as it was.
PreferredSizeWidget businessAppBar(BuildContext context, AppBar appBar) {
  final scope = ShellScope.maybeOf(context);
  if (scope == null || !scope.root) return appBar;
  final location = scope.location;
  final group = scope.group;
  // The association space has its own colored header (design D).
  if (group == 3) {
    final current = context.watch<CommunityScopeBloc>().state.current;
    if (current != null) return businessShellAssociationAppBar(context, appBar, location, current);
  }
  final parent = subPageParents[location];
  final pills = group >= 0 && parent == null && group != 3
      ? businessNavigation[group].items
      : const <BusinessNavItem>[];
  final showPills = pills.length > 1;
  final textExtra = (MediaQuery.textScalerOf(context).scale(14) - 14).clamp(0.0, double.infinity);
  final bottomHeight = appBar.bottom == null
      ? 0.0
      : appBar.bottom!.preferredSize.height + 4 + textExtra * 2;
  final showAssociation = group == 4;
  final height =
      8 +
      businessShellTitleRowHeight +
      (showAssociation ? businessShellAssociationHeight : 0) +
      (showPills ? businessShellTabsHeight : 0) +
      (showPills ? 0 : 8);
  final header = BusinessShellHeader(
    // With section tabs the tab names the page, so the header names the group.
    title: showPills ? Text(businessNavigation[group].label) : appBar.title,
    leading:
        appBar.leading ??
        (parent == null
            ? null
            : HeaderFrame(
                child: BackButton(
                  onPressed: () => Navigator.of(context).canPop()
                      ? Navigator.of(context).pop()
                      : context.go(parent),
                ),
              )),
    actions:
        (appBar.actions ?? const <Widget>[]).any((a) => a is ButtonStyleButton) &&
            (appBar.actions ?? const <Widget>[]).every(
              (a) => a is ButtonStyleButton || a is IconButton,
            )
        ? [HeaderFrame(child: BusinessShellHeaderActions(actions: appBar.actions!))]
        : appBar.actions ?? const [],
    location: location,
    pills: showPills ? pills : const [],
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

/// The association space (design D): its color fills the header with Back to the association
/// list, "Gói & hội phí", the association name (tap to switch) and the membership status; under
/// it the segmented control Bản tin · Sự kiện · Biểu quyết · Khảo sát.
PreferredSizeWidget businessShellAssociationAppBar(
  BuildContext context,
  AppBar appBar,
  String location,
  CommunityAssociation association,
) {
  final width = MediaQuery.sizeOf(context).width;
  final scaler = MediaQuery.textScalerOf(context);
  double measure(String text, TextStyle style, double maxWidth, int lines) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: lines,
    )..layout(maxWidth: maxWidth);
    final height = painter.height;
    painter.dispose();
    return height;
  }

  final nameHeight = measure(
    association.name,
    BusinessShellAssociationHeader.nameStyle,
    width - 40 - 28,
    2,
  );
  final statusHeight = measure(
    'Hội viên',
    BusinessShellAssociationHeader.statusStyle,
    width - 40,
    1,
  );
  final segments = 64.0 + (scaler.scale(13.5) - 13.5).clamp(0.0, double.infinity) * 2;
  final bottomHeight = appBar.bottom == null ? 0.0 : appBar.bottom!.preferredSize.height + 4;
  final height = 6 + 44 + 16 + nameHeight + 6 + statusHeight + 22 + segments;
  return PreferredSize(
    key: const ValueKey('business-header'),
    preferredSize: Size.fromHeight(height + bottomHeight),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        BusinessShellAssociationHeader(
          location: location,
          association: association,
          segments: segments,
        ),
        if (appBar.bottom != null) SizedBox(height: bottomHeight, child: appBar.bottom),
      ],
    ),
  );
}
