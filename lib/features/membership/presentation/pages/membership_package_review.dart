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
        useSafeArea: true,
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
                Text(title, style: AppTypography.titleLarge),
                const SizedBox(height: AppSpacing.s3),
                for (final detail in details)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.s3),
                    child: detail,
                  ),
                ExpansionTile(
                  initiallyExpanded: true,
                  title: Text('Điều kiện áp dụng', style: AppTypography.bodySemiBold),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(message, style: AppTypography.bodyMedium),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.pop(sheet, true),
                  child: Text(confirmLabel),
                ),
                const SizedBox(height: 8),
                TextButton(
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
