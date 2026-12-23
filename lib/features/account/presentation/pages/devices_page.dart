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
import '../../domain/account_error_messages.dart';
import '../../domain/account_models.dart';
import '../../domain/account_repository.dart';
import '../bloc/account_blocs.dart';
import '../widgets/settings_widgets.dart';

/// Devices IAM recorded for the account. A device exists only when a client sent a device
/// identifier at login; revoking it also ends that device's sessions (IAM behaviour).
class DevicesPage extends StatelessWidget {
  const DevicesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = context.read<AccountRepository>();
    return BlocProvider(
      create: (_) => RevocableListBloc<AccountDevice>(
        load: repository.devices,
        revoke: repository.revokeDevice,
      )..add(RevocableListLoadRequested()),
      child: const _DevicesView(),
    );
  }
}

class _DevicesView extends StatelessWidget {
  const _DevicesView();

  Future<void> _revoke(BuildContext context, AccountDevice device) async {
    final bloc = context.read<RevocableListBloc<AccountDevice>>();
    final confirmed = await showConfirmSheet(
      context,
      title: device.isCurrent ? 'Thu hồi chính máy này?' : 'Thu hồi thiết bị?',
      message: device.isCurrent
          ? 'Đây là máy bạn đang dùng. Bạn sẽ bị đăng xuất ngay và cần đăng nhập lại.'
          : 'Thiết bị sẽ bị đăng xuất và cần đăng nhập lại bằng mật khẩu để tiếp tục sử dụng.',
      confirmLabel: 'Thu hồi thiết bị',
    );
    if (confirmed) await bloc.ask(RevocableListRevokeRequested(device.id));
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<RevocableListBloc<AccountDevice>>();
    return Scaffold(
      appBar: dLargeTitleBar('Thiết bị'),
      body: SafeArea(
        child: BlocBuilder<RevocableListBloc<AccountDevice>, RevocableListState<AccountDevice>>(
          builder: (context, state) {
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
                  else if (state.items.isEmpty)
                    const ListStateView.message(
                      icon: Icons.phone_iphone_outlined,
                      message: 'Chưa có thiết bị nào được ghi nhận cho tài khoản này.',
                    )
                  else
                    for (final device in state.items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.s3),
                        child: _DeviceCard(
                          device: device,
                          revoking: state.revokingId == device.id,
                          onRevoke: device.revokedAt == null
                              ? () => _revoke(context, device)
                              : null,
                        ),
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

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({required this.device, required this.revoking, this.onRevoke});

  final AccountDevice device;
  final bool revoking;
  final VoidCallback? onRevoke;

  @override
  Widget build(BuildContext context) {
    final details = [device.platform, device.browser].whereType<String>().join(' · ');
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
                      device.deviceName ?? 'Thiết bị không tên',
                      style: AppTypography.bodySemiBold,
                    ),
                  ),
                  if (device.isCurrent) ...[
                    const SizedBox(width: AppSpacing.s2),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.primarySubtle,
                        borderRadius: AppRadius.sm,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s2,
                          vertical: AppSpacing.s1,
                        ),
                        child: Text(
                          'Thiết bị này',
                          style: AppTypography.caption.copyWith(color: AppColors.primary),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (details.isNotEmpty) Text(details, style: AppTypography.caption),
              const SizedBox(height: AppSpacing.s2),
              Text('Lần đầu: ${formatDateTime(device.firstSeenAt)}', style: AppTypography.caption),
              Text('Gần nhất: ${formatDateTime(device.lastSeenAt)}', style: AppTypography.caption),
              if (device.revokedAt != null)
                Text(
                  'Đã thu hồi: ${formatDateTime(device.revokedAt)}',
                  style: AppTypography.caption.copyWith(color: AppColors.textPrimary),
                ),
              if (onRevoke != null) ...[
                const SizedBox(height: AppSpacing.s2),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                  onPressed: revoking ? null : onRevoke,
                  child: Text(revoking ? 'Đang thu hồi…' : 'Thu hồi thiết bị'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
