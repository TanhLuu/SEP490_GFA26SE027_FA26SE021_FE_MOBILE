import 'package:flutter/painting.dart';
import 'package:flutter/material.dart' show TextTheme;

import 'app_colors.dart';

/// Type scale: one family, Be Vietnam Pro, in close steps (about 1.15 apart) so a phone screen
/// holds one clear title, row titles and quiet meta lines. Styles are getters: their colors
/// follow the palette.
abstract final class AppTypography {
  static const landingBrandFamily = 'serif';
  static const family = 'Be Vietnam Pro';

  /// Display face: page titles, section titles, hero lines.
  static const displayFamily = family;

  /// Display line of hero blocks and authentication pages.
  static TextStyle get brandTitle => TextStyle(
    fontFamily: displayFamily,
    fontFamilyFallback: const [family],
    fontSize: 28,
    height: 34 / 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
    color: AppColors.textPrimary,
  );

  /// Title of a top-level screen ("Giao thương", "Cộng đồng").
  static TextStyle get screenTitle => TextStyle(
    fontFamily: displayFamily,
    fontFamilyFallback: const [family],
    fontSize: 19,
    height: 24 / 19,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    color: AppColors.textPrimary,
  );

  static TextStyle get display => TextStyle(
    fontFamily: displayFamily,
    fontFamilyFallback: const [family],
    fontSize: 24,
    height: 30 / 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
    color: AppColors.textPrimary,
  );

  /// Page titles.
  static TextStyle get titleLarge => TextStyle(
    fontFamily: displayFamily,
    fontFamilyFallback: const [family],
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    color: AppColors.textPrimary,
  );

  /// Section headings, standing over their white sheets.
  static TextStyle get sectionTitle => titleLarge.copyWith(
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w700,
    letterSpacing: -.2,
  );

  /// Section headings.
  static TextStyle get titleMedium => TextStyle(
    fontFamily: displayFamily,
    fontFamilyFallback: const [family],
    fontSize: 17,
    height: 23 / 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    color: AppColors.textPrimary,
  );

  /// Card titles, app bar titles of detail pages.
  static TextStyle get titleSmall => TextStyle(
    fontFamily: family,
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static TextStyle get bodyLarge => TextStyle(
    fontFamily: family,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  /// Descriptions and secondary text.
  static TextStyle get bodyMedium => TextStyle(
    fontFamily: family,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  /// Row titles and emphasized body text.
  static TextStyle get bodySemiBold => TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 21 / 15,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static TextStyle get caption => TextStyle(
    fontFamily: family,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  /// Field labels.
  static TextStyle get label => TextStyle(
    fontFamily: family,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
  );

  /// Gold, letter-spaced overline above titles ("HỒ SƠ", "GIAO THƯƠNG").
  static TextStyle get eyebrow => TextStyle(
    fontFamily: family,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.4,
    color: AppColors.textSecondary,
  );

  static TextStyle get button => const TextStyle(
    fontFamily: family,
    fontSize: 16,
    height: 20 / 16,
    fontWeight: FontWeight.w600,
  );

  /// Material roles assembled from the same typography tokens.
  static TextTheme materialTextTheme() => TextTheme(
    displaySmall: AppTypography.display,
    headlineMedium: AppTypography.display,
    headlineSmall: AppTypography.titleLarge,
    titleLarge: AppTypography.titleMedium,
    titleMedium: AppTypography.titleSmall,
    titleSmall: AppTypography.bodySemiBold,
    bodyLarge: AppTypography.bodyLarge,
    bodyMedium: AppTypography.bodyMedium,
    bodySmall: AppTypography.caption,
    labelLarge: AppTypography.button,
    labelMedium: AppTypography.label,
    labelSmall: AppTypography.caption,
  );
}
