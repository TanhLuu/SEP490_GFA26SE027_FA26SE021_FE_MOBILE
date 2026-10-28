import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Shared authentication styling follows the app's saved appearance choice.
abstract final class LoginTheme {
  static Color get background => AppColors.isDark ? const Color(0xFF080F1D) : palette.scaffold;
  static Color get surface => AppColors.isDark ? const Color(0xFF111827) : palette.surface;
  static Color get input => AppColors.isDark ? const Color(0xFF0E1625) : palette.inputFill;
  static const blue = Color(0xFF428BFF);
  static const violet = Color(0xFF9670FF);
  static const gradient = LinearGradient(colors: [blue, violet]);
  static AppPalette get palette => AppColors.palette;

  static ThemeData of(BuildContext context) {
    final base = Theme.of(context);
    final border = OutlineInputBorder(
      borderRadius: AppRadius.lg,
      borderSide: BorderSide(color: palette.border),
    );
    return base.copyWith(
      brightness: base.brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: blue,
        brightness: base.brightness,
        surface: surface,
        onSurface: palette.textPrimary,
        primary: blue,
        error: palette.danger,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: palette.textPrimary,
        displayColor: palette.textPrimary,
      ),
      iconTheme: IconThemeData(color: palette.textSecondary),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        fillColor: input,
        labelStyle: AppTypography.bodyLarge.copyWith(color: palette.textSecondary),
        floatingLabelStyle: AppTypography.bodyMedium.copyWith(color: palette.link),
        suffixIconColor: palette.textSecondary,
        helperStyle: AppTypography.caption.copyWith(color: palette.textMuted),
        errorStyle: AppTypography.caption.copyWith(color: palette.danger),
        border: border,
        enabledBorder: border,
        disabledBorder: border,
        focusedBorder: border.copyWith(borderSide: const BorderSide(color: blue, width: 1.6)),
        errorBorder: border.copyWith(borderSide: BorderSide(color: palette.danger)),
        focusedErrorBorder: border.copyWith(
          borderSide: BorderSide(color: palette.danger, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(AppSpacing.minTouchTarget, 52),
          backgroundColor: Colors.transparent,
          foregroundColor: palette.textInverse,
          disabledBackgroundColor: Colors.transparent,
          disabledForegroundColor: palette.textInverseMuted,
          shadowColor: Colors.transparent,
          textStyle: AppTypography.button,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.link,
          disabledForegroundColor: palette.textMuted,
          minimumSize: const Size(AppSpacing.minTouchTarget, AppSpacing.minTouchTarget),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: base.outlinedButtonTheme.style?.copyWith(
          backgroundColor: WidgetStatePropertyAll(surface),
          foregroundColor: WidgetStatePropertyAll(palette.link),
        ),
      ),
    );
  }
}
