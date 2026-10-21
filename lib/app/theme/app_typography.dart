import 'package:flutter/painting.dart';

import 'app_colors.dart';

/// Type scale: Be Vietnam Pro for the interface, Bricolage Grotesque for display lines (page and
/// section titles, greetings, big figures). Styles are getters: their colors follow the palette.
abstract final class AppTypography {
  static const family = 'Be Vietnam Pro';

  /// Display face: page titles, section titles, hero lines.
  static const displayFamily = 'Bricolage Grotesque';

  /// Display line of hero blocks and authentication pages.
  static TextStyle get brandTitle => TextStyle(
    fontFamily: displayFamily,
    fontFamilyFallback: const [family],
    fontSize: 30,
    height: 36 / 30,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.6,
    color: AppColors.textPrimary,
  );

  /// Title of a top-level screen ("Giao thương", "Cộng đồng").
  static TextStyle get screenTitle => TextStyle(
    fontFamily: displayFamily,
    fontFamilyFallback: const [family],
    fontSize: 28,
    height: 32 / 28,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
    color: AppColors.textPrimary,
  );

  /// Section heading inside a screen ("Việc cần theo dõi").
  static TextStyle get sectionTitle => TextStyle(
    fontFamily: displayFamily,
    fontFamilyFallback: const [family],
    fontSize: 19,
    height: 24 / 19,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    color: AppColors.textPrimary,
  );

  static TextStyle get display => TextStyle(
    fontFamily: displayFamily,
    fontFamilyFallback: const [family],
    fontSize: 28,
    height: 34 / 28,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
    color: AppColors.textPrimary,
  );

  /// Page titles.
  static TextStyle get titleLarge => TextStyle(
    fontFamily: displayFamily,
    fontFamilyFallback: const [family],
    fontSize: 26,
    height: 32 / 26,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
    color: AppColors.textPrimary,
  );

  /// Section headings.
  static TextStyle get titleMedium => TextStyle(
    fontFamily: displayFamily,
    fontFamilyFallback: const [family],
    fontSize: 19,
    height: 24 / 19,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    color: AppColors.textPrimary,
  );

  /// Card titles, app bar titles of detail pages.
  static TextStyle get titleSmall => TextStyle(
    fontFamily: family,
    fontSize: 16.5,
    height: 23 / 16.5,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  static TextStyle get bodyLarge => TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 23 / 15,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  /// Descriptions and secondary text.
  static TextStyle get bodyMedium => TextStyle(
    fontFamily: family,
    fontSize: 14,
    height: 21 / 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  /// Row titles and emphasized body text.
  static TextStyle get bodySemiBold => TextStyle(
    fontFamily: family,
    fontSize: 14.5,
    height: 21 / 14.5,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static TextStyle get caption => TextStyle(
    fontFamily: family,
    fontSize: 12.5,
    height: 18 / 12.5,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  /// Field labels.
  static TextStyle get label => TextStyle(
    fontFamily: family,
    fontSize: 12.5,
    height: 18 / 12.5,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
  );

  /// Gold, letter-spaced overline above titles ("HỒ SƠ", "GIAO THƯƠNG").
  static TextStyle get eyebrow => TextStyle(
    fontFamily: family,
    fontSize: 11,
    height: 16 / 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.8,
    color: AppColors.accentStrong,
  );

  static TextStyle get button => const TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
  );
}
