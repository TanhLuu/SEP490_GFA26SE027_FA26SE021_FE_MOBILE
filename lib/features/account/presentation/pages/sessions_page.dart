import 'package:flutter/material.dart';
import '../../../../core/widgets/d_list.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import 'package:bizconnect_mobile/features/auth/auth_api.dart';
import '../../domain/account_error_messages.dart';
import '../../domain/account_models.dart';
import '../../domain/account_repository.dart';
import '../bloc/account_blocs.dart';
import '../widgets/settings_widgets.dart';

/// Active sessions of the account (IAM also returns ended ones; they are filtered out here).
/// The current session is labelled and is ended with "Đăng xuất" instead of a revoke button.
class SessionsPage extends StatelessWidget {
  const SessionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = context.read<AccountRepository>();
    return BlocProvider(
      create: (_) => RevocableListBloc<AccountSession>(
        load: repository.sessions,
        revoke: repository.revokeSession,
      )..add(RevocableListLoadRequested()),
      child: const _SessionsView(),
    );
  }
}

class _SessionsView extends StatelessWidget {
  const _SessionsView();

  Future<void> _revoke(BuildContext context, AccountSession session) async {
    final bloc = context.read<RevocableListBloc<AccountSession>>();
    final confirmed = await showConfirmSheet(
      context,
      title: 'Kết thúc phiên đăng nhập?',
      message: 'Thiết bị đang dùng phiên này sẽ bị đăng xuất.',
      confirmLabel: 'Kết thúc phiên',
    );
    if (confirmed) await bloc.ask(RevocableListRevokeRequested(session.id));
  }

  Future<void> _logoutAll(BuildContext context) async {
    final auth = context.read<AuthBloc>();
    final confirmed = await showConfirmSheet(
      context,
      title: 'Đăng xuất khỏi mọi thiết bị?',
      message: 'Tất cả phiên đăng nhập của tài khoản, kể cả phiên này, sẽ kết thúc.',
      confirmLabel: 'Đăng xuất tất cả',
    );
    if (confirmed) auth.add(const AuthLogoutRequested(allDevices: true));
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<RevocableListBloc<AccountSession>>();
    return Scaffold(
      appBar: dLargeTitleBar('Phiên đăng nhập'),
      body: SafeArea(
        child: BlocBuilder<RevocableListBloc<AccountSession>, RevocableListState<AccountSession>>(
          builder: (context, state) {
            final now = DateTime.now();
            final active = state.items.where((s) => s.isActiveAt(now)).toList()
              ..sort((a, b) => a.isCurrent == b.isCurrent ? 0 : (a.isCurrent ? -1 : 1));
            return RefreshIndicator(
              onRefresh: () => bloc.ask(RevocableListLoadRequested()),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.screen),
                children: [
                  if (state.actionFailure != null) ...[
                    InlineAlert(
                      tone: AlertTone.danger,
                      message: accountFailureMessage(state.actionFailure!),
                    ),
                    const SizedBox(height: AppSpacing.s4),
                  ],
                  if (state.loading && state.items.isEmpty)
                    const ListStateView.loading()
                  else if (state.loadFailure != null)
                    ListStateView.message(
                      icon: Icons.cloud_off_outlined,
                      message: accountFailureMessage(state.loadFailure!),
                      onRetry: () => bloc.add(RevocableListLoadRequested()),
                    )
                  else if (active.isEmpty)
                    const ListStateView.message(
                      icon: Icons.devices_outlined,
                      message: 'Không có phiên đăng nhập nào đang hoạt động.',
                    )
                  else
                    for (final session in active)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.s3),
                        child: _SessionCard(
                          session: session,
                          revoking: state.revokingId == session.id,
                          onRevoke: session.isCurrent ? null : () => _revoke(context, session),
                        ),
                      ),
                  const SizedBox(height: AppSpacing.s4),
                  LoadingButton(
                    label: 'Đăng xuất khỏi mọi thiết bị',
                    variant: LoadingButtonVariant.outline,
                    onPressed: () => _logoutAll(context),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({required this.session, required this.revoking, this.onRevoke});

  final AccountSession session;
  final bool revoking;
  final VoidCallback? onRevoke;

  @override
  Widget build(BuildContext context) {
    // Only fields IAM returns; nothing is inferred (no location lookup).
    final client = [
      session.deviceName,
      session.platform,
      session.browser,
    ].whereType<String>().where((v) => v.isNotEmpty).join(' · ');
    return SettingsGroup(
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      client.isEmpty ? 'Phiên đăng nhập' : client,
                      style: AppTypography.bodySemiBold,
                    ),
                  ),
                  if (session.isCurrent) const _Badge('Phiên này'),
                ],
              ),
              const SizedBox(height: AppSpacing.s2),
              Text('Bắt đầu: ${formatDateTime(session.createdAt)}', style: AppTypography.caption),
              Text(
                'Hoạt động gần nhất: ${formatDateTime(session.lastSeenAt)}',
                style: AppTypography.caption,
              ),
              Text(
                'Hết hạn: ${formatDateTime(session.absoluteExpiresAt)}',
                style: AppTypography.caption,
              ),
              if (session.ipAddress != null)
                Text('Địa chỉ IP: ${session.ipAddress}', style: AppTypography.caption),
              if (session.mfaVerified) Text('Đã xác thực hai lớp', style: AppTypography.caption),
              if (onRevoke != null) ...[
                const SizedBox(height: AppSpacing.s2),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                    onPressed: revoking ? null : onRevoke,
                    child: Text(revoking ? 'Đang kết thúc…' : 'Kết thúc phiên'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: AppColors.primarySubtle, borderRadius: AppRadius.pill),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2, vertical: 2),
        child: Text(
          text,
          style: AppTypography.caption.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
