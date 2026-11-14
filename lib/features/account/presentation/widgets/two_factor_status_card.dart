import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/date_format.dart';

import '../../domain/account_models.dart';

import 'settings_widgets.dart';

class TwoFactorStatusCard extends StatelessWidget {
  const TwoFactorStatusCard({super.key, required this.status});

  final MfaStatus status;

  @override
  Widget build(BuildContext context) {
    return SettingsGroup(
      children: [
        ListTile(
          minTileHeight: 56,
          leading: Icon(
            status.enabled ? Icons.verified_user : Icons.gpp_maybe_outlined,
            color: status.enabled ? AppColors.success : AppColors.textMuted,
          ),
          title: Text(status.enabled ? 'Đang bật' : 'Chưa bật', style: AppTypography.bodySemiBold),
          subtitle: Text(
            status.enabled
                ? 'Ứng dụng xác thực (TOTP)'
                : 'Bật để bảo vệ tài khoản bằng mã từ ứng dụng xác thực.',
            style: AppTypography.caption,
          ),
        ),
        if (status.enabled) ...[
          DetailRow(label: 'Kích hoạt lúc', value: formatDateTime(status.verifiedAt)),
          DetailRow(label: 'Mã khôi phục còn lại', value: '${status.recoveryCodesRemaining}'),
        ],
      ],
    );
  }
}
