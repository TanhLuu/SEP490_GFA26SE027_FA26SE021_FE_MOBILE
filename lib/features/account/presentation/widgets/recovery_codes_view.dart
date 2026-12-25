import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../../core/widgets/unsaved_changes.dart';
import '../../domain/account_models.dart';

/// Shows recovery codes exactly once. They are never stored; the user confirms they saved them.
class RecoveryCodesView extends StatefulWidget {
  const RecoveryCodesView({super.key, required this.codes, required this.onDone});

  final RecoveryCodes codes;
  final VoidCallback onDone;

  @override
  State<RecoveryCodesView> createState() => _RecoveryCodesViewState();
}

class _RecoveryCodesViewState extends State<RecoveryCodesView> {
  bool _saved = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.codes.codes.join('\n')));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Đã sao chép mã khôi phục.')));
  }

  Future<void> _download() async {
    final text = [
      'Mã khôi phục BizConnect',
      'Mỗi mã chỉ dùng được một lần. Cất tệp ở nơi riêng tư, không gửi cho người khác.',
      '',
      ...widget.codes.codes,
      '',
    ].join('\r\n');
    String? message;
    try {
      final saved = await FilePicker.saveFile(
        fileName: 'bizconnect-ma-khoi-phuc.txt',
        // The byte order mark lets other apps recognise the Vietnamese text.
        bytes: utf8.encode('\uFEFF$text'),
        mimeType: 'text/plain',
      );
      if (saved != null) message = 'Đã lưu tệp mã khôi phục.';
    } on Object {
      message = 'Chưa lưu được tệp. Hãy dùng “Sao chép mã”.';
    }
    if (!mounted || message == null) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final reauth = widget.codes.requiresReauthentication;
    return UnsavedChanges(
      dirty: !_saved,
      title: 'Chưa lưu mã khôi phục?',
      message: 'Các mã này chỉ hiện một lần. Rời trang bây giờ là không xem lại được.',
      confirmLabel: 'Rời trang, không lưu mã',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const InlineAlert(
            tone: AlertTone.warning,
            message:
                'Lưu các mã khôi phục ở nơi an toàn. Mỗi mã dùng được một lần và sẽ không được '
                'hiển thị lại.',
          ),
          const SizedBox(height: AppSpacing.s4),
          DecoratedBox(
            decoration: BoxDecoration(color: AppColors.inputFill, borderRadius: AppRadius.md),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s4),
              child: Wrap(
                spacing: AppSpacing.s4,
                runSpacing: AppSpacing.s2,
                children: [
                  for (final code in widget.codes.codes)
                    SelectableText(
                      code,
                      style: AppTypography.bodySemiBold.copyWith(fontFamily: 'monospace'),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s3),
          LoadingButton(
            label: 'Lưu tệp mã',
            variant: LoadingButtonVariant.outline,
            onPressed: _download,
          ),
          const SizedBox(height: AppSpacing.s2),
          LoadingButton(
            label: 'Sao chép mã',
            variant: LoadingButtonVariant.outline,
            onPressed: _copy,
          ),
          const SizedBox(height: AppSpacing.s2),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _saved,
            onChanged: (value) => setState(() => _saved = value ?? false),
            title: Text('Tôi đã lưu các mã khôi phục', style: AppTypography.bodyMedium),
          ),
          if (reauth)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s3),
              child: Text(
                'Xác thực hai lớp đã bật. Mọi phiên đăng nhập đã kết thúc, bạn cần đăng nhập lại.',
                style: AppTypography.caption,
              ),
            ),
          LoadingButton(
            label: reauth ? 'Đăng nhập lại' : 'Xong',
            onPressed: _saved ? widget.onDone : null,
          ),
        ],
      ),
    );
  }
}
