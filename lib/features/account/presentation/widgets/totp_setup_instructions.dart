import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../domain/account_models.dart';
import 'settings_widgets.dart';

class TotpSetupInstructions extends StatelessWidget {
  const TotpSetupInstructions({super.key, required this.setup});
  final TotpSetup setup;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SettingsSectionLabel('Thêm tài khoản vào ứng dụng xác thực'),
      if (setup.otpauthUri.startsWith('otpauth://')) ...[
        Text(
          'Dùng ứng dụng xác thực (Google Authenticator, Microsoft Authenticator…) theo một trong '
          'các cách sau.',
          style: AppTypography.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.s3),
        LoadingButton(
          label: 'Thêm vào ứng dụng xác thực trên máy này',
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            final opened = await launchUrl(
              Uri.parse(setup.otpauthUri),
              mode: LaunchMode.externalApplication,
            ).catchError((_) => false);
            if (!opened) {
              messenger.showSnackBar(
                const SnackBar(
                  content: Text(
                    'Máy chưa có ứng dụng xác thực. Cài Google Authenticator hoặc Microsoft '
                    'Authenticator, hoặc nhập khóa thủ công bên dưới.',
                  ),
                ),
              );
            }
          },
        ),
        const SizedBox(height: AppSpacing.s4),
        Text('Hoặc quét mã QR bằng thiết bị khác', style: AppTypography.caption),
        const SizedBox(height: AppSpacing.s2),
        _AuthenticatorQr(uri: setup.otpauthUri),
        const SizedBox(height: AppSpacing.s4),
        Text('Hoặc nhập khóa thủ công', style: AppTypography.caption),
      ] else
        Text(
          'Trong ứng dụng xác thực, chọn nhập khóa thủ công và dùng khóa bên dưới.',
          style: AppTypography.bodyMedium,
        ),
      const SizedBox(height: AppSpacing.s2),
      _ManualAuthenticatorKey(setup: setup),
    ],
  );
}

class _AuthenticatorQr extends StatelessWidget {
  const _AuthenticatorQr({required this.uri});
  final String uri;
  @override
  Widget build(BuildContext context) => Center(
    child: DecoratedBox(
      decoration: const BoxDecoration(color: Colors.white, borderRadius: AppRadius.md),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s3),
        child: QrImageView(
          data: uri,
          size: 200,
          backgroundColor: Colors.white,
          semanticsLabel: 'Mã QR để thêm tài khoản BizConnect vào ứng dụng xác thực',
        ),
      ),
    ),
  );
}

class _ManualAuthenticatorKey extends StatelessWidget {
  const _ManualAuthenticatorKey({required this.setup});
  final TotpSetup setup;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(color: AppColors.inputFill, borderRadius: AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tài khoản: ${setup.accountName}', style: AppTypography.caption),
              const SizedBox(height: AppSpacing.s2),
              SelectableText(
                setup.manualKey.replaceAllMapped(RegExp('.{4}'), (m) => '${m[0]} ').trim(),
                style: AppTypography.bodySemiBold.copyWith(fontFamily: 'monospace'),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.s3),
      LoadingButton(
        label: 'Sao chép khóa',
        variant: LoadingButtonVariant.outline,
        onPressed: () async {
          final messenger = ScaffoldMessenger.of(context);
          await Clipboard.setData(ClipboardData(text: setup.manualKey));
          messenger.showSnackBar(const SnackBar(content: Text('Đã sao chép khóa.')));
        },
      ),
    ],
  );
}
