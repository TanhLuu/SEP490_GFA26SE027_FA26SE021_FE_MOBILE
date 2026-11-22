import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/appearance.dart';
import '../../../../core/widgets/app_ui.dart';
import '../../../../core/auth/access_context.dart';
import '../../../../core/widgets/loading_button.dart';
import 'package:bizconnect_mobile/features/auth/auth_api.dart';
import '../account_route_paths.dart';
import '../widgets/account_summary_card.dart';
import '../widgets/settings_widgets.dart';
import '../../../../app/router/business_shell.dart';

/// Account self-service hub. Account-level only: works for every authenticated user, including
/// accounts whose application context is unresolved or Web-only.
class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  bool _signingOut = false;

  void _logout({bool allDevices = false}) {
    if (_signingOut) return;
    setState(() => _signingOut = true);
    context.read<AuthBloc>().add(AuthLogoutRequested(allDevices: allDevices));
  }

  @override
  Widget build(BuildContext context) {
    final account = context.select((AuthBloc bloc) => bloc.state.account);
    if (account == null) return const Scaffold();
    final access = context.select((AuthBloc bloc) => bloc.state.access);
    final businessOwner = access is ResolvedAccess && access.role == SystemRole.businessOwner;

    return Scaffold(
      appBar: businessAppBar(
        context,
        AppBar(
          title: const Text('Tài khoản của tôi'),
          // Reached by push from the Web-only / access-unavailable screens: offer the way back.
          leading: context.canPop() ? BackButton(onPressed: () => context.pop()) : null,
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            AccountSummaryCard(account: account),
            const SizedBox(height: AppSpacing.s2),
            if (AppearanceScope.maybeOf(context) case final appearance?) ...[
              const SettingsSectionLabel('Giao diện'),
              SettingsGroup(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.s2),
                    child: SegmentedChoice<ThemeMode>(
                      options: const [
                        (ThemeMode.system, 'Theo hệ thống'),
                        (ThemeMode.light, 'Sáng'),
                        (ThemeMode.dark, 'Tối'),
                      ],
                      selected: appearance.value,
                      onChanged: appearance.choose,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s3),
            ],
            const SettingsSectionLabel('Tài khoản'),
            SettingsGroup(
              children: [
                SettingsTile(
                  icon: Icons.person_outline,
                  title: 'Hồ sơ cá nhân',
                  subtitle: 'Họ và tên, số điện thoại',
                  onTap: () => context.push(AccountRoutePaths.profile),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s3),
            const SettingsSectionLabel('Bảo mật'),
            const _AccountSecurityGroup(),
            const SizedBox(height: AppSpacing.s8),
            // A business owner signs out (here or everywhere) from the Doanh nghiệp tab; other
            // accounts have only this page.
            if (!businessOwner) ...[
              LoadingButton(label: 'Đăng xuất', loading: _signingOut, onPressed: () => _logout()),
              const SizedBox(height: AppSpacing.s3),
              LoadingButton(
                label: 'Đăng xuất khỏi mọi thiết bị',
                variant: LoadingButtonVariant.outline,
                onPressed: _signingOut ? null : () => _logout(allDevices: true),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AccountSecurityGroup extends StatelessWidget {
  const _AccountSecurityGroup();

  @override
  Widget build(BuildContext context) {
    return SettingsGroup(
      children: [
        SettingsTile(
          icon: Icons.lock_outline,
          title: 'Đổi mật khẩu',
          onTap: () => context.push(AccountRoutePaths.password),
        ),
        SettingsTile(
          icon: Icons.verified_user_outlined,
          title: 'Xác thực hai lớp',
          subtitle: 'Ứng dụng xác thực và mã khôi phục',
          onTap: () => context.push(AccountRoutePaths.twoFactor),
        ),
        SettingsTile(
          icon: Icons.devices_outlined,
          title: 'Phiên đăng nhập',
          subtitle: 'Các phiên đang hoạt động',
          onTap: () => context.push(AccountRoutePaths.sessions),
        ),
        SettingsTile(
          icon: Icons.phone_iphone_outlined,
          title: 'Thiết bị',
          onTap: () => context.push(AccountRoutePaths.devices),
        ),
      ],
    );
  }
}
