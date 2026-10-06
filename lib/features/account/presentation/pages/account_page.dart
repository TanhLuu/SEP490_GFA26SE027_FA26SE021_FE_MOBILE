import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../widgets/account_summary_card.dart';

String? _formatDate(DateTime? value) {
  if (value == null) return null;
  final local = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(local.day)}/${two(local.month)}/${local.year} ${two(local.hour)}:${two(local.minute)}';
}

/// Personal account details and sign-out. Neutral self-service: not a business dashboard. Profile
/// editing, password and session management arrive with the Account self-service phase.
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

    return Scaffold(
      appBar: AppBar(title: const Text('Tài khoản của tôi')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            AccountSummaryCard(account: account),
            const SizedBox(height: AppSpacing.s6),
            const _SectionLabel('Thông tin cá nhân'),
            const SizedBox(height: AppSpacing.s2),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
                child: Column(
                  children: [
                    _DetailRow(label: 'Số điện thoại', value: account.phone),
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
            const _SectionLabel('Phiên đăng nhập'),
            const SizedBox(height: AppSpacing.s2),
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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text,
        style: AppTypography.caption.copyWith(
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}
