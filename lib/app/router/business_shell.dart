import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/access_context.dart';
import '../../core/widgets/brand_mark.dart';
import '../../features/community/presentation/community_routes.dart';
import '../../features/company/presentation/company_routes.dart';
import '../../features/company/presentation/widgets/company_standing.dart';
import '../../features/support/presentation/support_pages.dart';
import '../../features/membership/presentation/membership_routes.dart';
import '../../features/networking/presentation/networking_routes.dart';
import '../../features/notification/presentation/notification_pages.dart';
import '../../features/notification/presentation/notification_routes.dart';
import '../../features/payment/presentation/payment_routes.dart';
import '../../features/account/presentation/account_route_paths.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Routes of the BUSINESS_OWNER application (the only role the mobile app serves).
abstract final class BusinessRoutePaths {
  static const home = '/home';
  static const account = AccountRoutePaths.account;
  static const notifications = notificationsPath;

  static const all = {home, account, notifications};
}

/// Authenticated Business Owner shell: top-level destinations in a bottom navigation bar. Business
/// destinations (company, events, networking, …) are added here with their features.
class BusinessShell extends StatelessWidget {
  const BusinessShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  static const _destinations = [
    (path: BusinessRoutePaths.home, label: 'Trang chủ', icon: Icons.home_outlined),
    (path: companyPath, label: 'Công ty', icon: Icons.business_outlined),
    (path: membershipsPath, label: 'Hội viên', icon: Icons.groups_outlined),
    (path: communityPath, label: 'Cộng đồng', icon: Icons.forum_outlined),
    (path: paymentsPath, label: 'Thanh toán', icon: Icons.payments_outlined),
    (path: BusinessRoutePaths.account, label: 'Tài khoản', icon: Icons.person_outline),
  ];

  @override
  Widget build(BuildContext context) {
    // `/account` is also opened by Web-only / unresolved accounts: they get no business navigation.
    final isBusinessOwner = context.select(
      (AuthBloc bloc) =>
          bloc.state.access is ResolvedAccess &&
          (bloc.state.access! as ResolvedAccess).role == SystemRole.businessOwner,
    );
    if (!isBusinessOwner) return child;
    final index = _destinations.indexWhere(
      (d) => d.path == location || location.startsWith('${d.path}/'),
    );
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index < 0 ? 0 : index,
        onDestinationSelected: (i) => context.go(_destinations[i].path),
        destinations: [
          for (final d in _destinations) NavigationDestination(icon: Icon(d.icon), label: d.label),
        ],
      ),
    );
  }
}

/// Business Owner home placeholder. Data-free on purpose: no fake metrics or company names.
class BusinessHomePage extends StatelessWidget {
  const BusinessHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final name = context.select((AuthBloc bloc) => bloc.state.account?.displayName);
    return Scaffold(
      appBar: AppBar(title: const BrandMark(), actions: const [NotificationBellButton()]),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.primarySubtle,
                borderRadius: AppRadius.lg,
                border: Border.fromBorderSide(BorderSide(color: AppColors.primaryContainer)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name == null || name.isEmpty ? 'Xin chào' : 'Xin chào, $name',
                      style: AppTypography.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.s1),
                    const Text(
                      'Khu vực dành cho doanh nghiệp hội viên trên BizConnect.',
                      style: AppTypography.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s4),
            const CompanySuspensionNotice(),
            ListTile(
              leading: const Icon(Icons.business_outlined),
              title: const Text('Hồ sơ doanh nghiệp'),
              subtitle: const Text('Liên hệ, sản phẩm, năng lực và hiển thị'),
              onTap: () => context.go(companyPath),
            ),
            ListTile(
              leading: const Icon(Icons.groups_outlined),
              title: const Text('Hội viên hiệp hội'),
              subtitle: const Text('Hồ sơ, lời mời, quyền lợi và ưu đãi'),
              onTap: () => context.go(membershipsPath),
            ),
            ListTile(
              leading: const Icon(Icons.forum_outlined),
              title: const Text('Cộng đồng hiệp hội'),
              subtitle: const Text('Tin tức, khảo sát, biểu quyết và sự kiện'),
              onTap: () => context.go(communityPath),
            ),
            ListTile(
              leading: const Icon(Icons.handshake_outlined),
              title: const Text('Giao thương B2B'),
              subtitle: const Text('Danh bạ, nhu cầu, kết nối, lịch hẹn và danh thiếp số'),
              onTap: () => context.go(networkingPath),
            ),
            ListTile(
              leading: const Icon(Icons.payments_outlined),
              title: const Text('Thanh toán hội viên'),
              subtitle: const Text('Khoản phí, giao dịch, biên nhận'),
              onTap: () => context.go(paymentsPath),
            ),
            ListTile(
              leading: const Icon(Icons.support_agent_outlined),
              title: const Text('Hỗ trợ'),
              subtitle: const Text('Gửi yêu cầu tới quản trị nền tảng'),
              onTap: () => context.push(supportPath),
            ),
          ],
        ),
      ),
    );
  }
}
