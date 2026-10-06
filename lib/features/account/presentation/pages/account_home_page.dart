import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/auth/auth_models.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';

const _statusLabels = {
  AccountStatus.pendingVerification: 'Chờ xác thực email',
  AccountStatus.active: 'Đang hoạt động',
  AccountStatus.locked: 'Đang bị khóa',
  AccountStatus.suspended: 'Tạm ngưng',
  AccountStatus.deactivated: 'Ngừng hoạt động',
  AccountStatus.unknown: 'Không xác định',
};

String? _formatDate(DateTime? value) {
  if (value == null) return null;
  final local = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(local.day)}/${two(local.month)}/${local.year} ${two(local.hour)}:${two(local.minute)}';
}

/// Minimal authenticated landing: proves session + routing and offers sign-out. Business Owner
/// features (company, events, networking…) arrive in later capabilities.
class AccountHomePage extends StatefulWidget {
  const AccountHomePage({super.key});

  @override
  State<AccountHomePage> createState() => _AccountHomePageState();
}

class _AccountHomePageState extends State<AccountHomePage> {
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

    return Scaffold(
      appBar: AppBar(title: const Text('Tài khoản của tôi')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            Text('Xin chào, ${account.displayName}', style: AppTypography.titleMedium),
            const SizedBox(height: AppSpacing.s4),
            const InlineAlert(
              message:
                  'Các chức năng dành cho Chủ doanh nghiệp sẽ được bổ sung trong các bản cập nhật tiếp theo.',
            ),
            const SizedBox(height: AppSpacing.s4),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
                child: Column(
                  children: [
                    _DetailRow(label: 'Email', value: account.email),
                    const Divider(),
                    _DetailRow(label: 'Số điện thoại', value: account.phone),
                    const Divider(),
                    _DetailRow(label: 'Trạng thái', value: _statusLabels[account.status]),
                    const Divider(),
                    _DetailRow(
                      label: 'Xác thực email',
                      value: _formatDate(account.emailVerifiedAt),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s6),
            LoadingButton(label: 'Đăng xuất', loading: _signingOut, onPressed: () => _logout()),
            const SizedBox(height: AppSpacing.s3),
            LoadingButton(
              label: 'Đăng xuất khỏi mọi thiết bị',
              variant: LoadingButtonVariant.outline,
              onPressed: _signingOut ? null : () => _logout(allDevices: true),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.caption),
          const SizedBox(height: AppSpacing.s1),
          Text(value ?? 'Chưa cập nhật', style: AppTypography.bodyLarge),
        ],
      ),
    );
  }
}
