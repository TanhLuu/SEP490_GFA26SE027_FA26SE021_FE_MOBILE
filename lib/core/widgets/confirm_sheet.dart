import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';

/// Bottom-sheet confirmation for destructive actions (UI-UX-GUIDELINES §7). Resolves to true only
/// when the user taps the confirm button.
Future<bool> showConfirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final confirmed = await showModalBottomSheet<bool>(
    useSafeArea: true,
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screen,
          0,
          AppSpacing.screen,
          AppSpacing.s4 + MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, child: Text(title, style: AppTypography.titleLarge)),
            const SizedBox(height: AppSpacing.s3),
            Text(message, style: AppTypography.bodyMedium),
            const SizedBox(height: AppSpacing.s6),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.dangerAction,
                foregroundColor: AppColors.onPrimary,
              ),
              onPressed: () => Navigator.of(sheetContext).pop(true),
              child: Text(confirmLabel),
            ),
            const SizedBox(height: AppSpacing.s2),
            OutlinedButton(
              onPressed: () => Navigator.of(sheetContext).pop(false),
              child: const Text('Hủy'),
            ),
          ],
        ),
      ),
    ),
  );
  return confirmed ?? false;
}
