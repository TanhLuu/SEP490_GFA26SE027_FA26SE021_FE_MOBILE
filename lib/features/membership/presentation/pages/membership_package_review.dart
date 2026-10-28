import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

Future<bool> showPackageReview(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  List<Widget> details = const [],
}) async {
  return await showModalBottomSheet<bool>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        showDragHandle: true,
        backgroundColor: AppColors.surface,
        builder: (sheet) => SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screen,
              0,
              AppSpacing.screen,
              AppSpacing.s4 + MediaQuery.viewInsetsOf(sheet).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: AppTypography.titleSmall),
                const SizedBox(height: AppSpacing.s3),
                Text(message),
                const SizedBox(height: AppSpacing.s3),
                for (final detail in details)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.s3),
                    child: detail,
                  ),
                FilledButton(
                  onPressed: () => Navigator.pop(sheet, true),
                  child: Text(confirmLabel),
                ),
                OutlinedButton(
                  onPressed: () => Navigator.pop(sheet, false),
                  child: const Text('Quay lại'),
                ),
              ],
            ),
          ),
        ),
      ) ??
      false;
}
