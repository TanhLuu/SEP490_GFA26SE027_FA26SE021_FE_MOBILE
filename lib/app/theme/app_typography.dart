import 'package:flutter/painting.dart';

import 'app_colors.dart';

/// Type scale: Be Vietnam Pro for the interface, Playfair Display for brand display lines.
abstract final class AppTypography {
  static const family = 'Be Vietnam Pro';

  /// Display serif: greetings, hero titles, authentication headings.
  static const serifFamily = 'Playfair Display';

  /// Serif display line of hero blocks and authentication pages.
  static const brandTitle = TextStyle(
    fontFamily: serifFamily,
    fontSize: 30,
    height: 38 / 30,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.4,
    color: AppColors.textPrimary,
  );

  static const display = TextStyle(
    fontFamily: family,
    fontSize: 28,
    height: 36 / 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    color: AppColors.textPrimary,
  );

  /// Page titles.
  static const titleLarge = TextStyle(
    fontFamily: family,
    fontSize: 26,
    height: 32 / 26,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    color: AppColors.textPrimary,
  );

  /// Section headings.
  static const titleMedium = TextStyle(
    fontFamily: family,
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  /// Card titles, app bar titles of detail pages.
  static const titleSmall = TextStyle(
    fontFamily: family,
    fontSize: 16.5,
    height: 23 / 16.5,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  static const bodyLarge = TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 23 / 15,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  /// Descriptions and secondary text.
  static const bodyMedium = TextStyle(
    fontFamily: family,
    fontSize: 14,
    height: 21 / 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  /// Row titles and emphasized body text.
  static const bodySemiBold = TextStyle(
    fontFamily: family,
    fontSize: 14.5,
    height: 21 / 14.5,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const caption = TextStyle(
    fontFamily: family,
    fontSize: 12.5,
    height: 18 / 12.5,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  /// Field labels.
  static const label = TextStyle(
    fontFamily: family,
    fontSize: 12.5,
    height: 18 / 12.5,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
  );

  /// Gold, letter-spaced overline above titles ("HỒ SƠ", "GIAO THƯƠNG").
  static const eyebrow = TextStyle(
    fontFamily: family,
    fontSize: 11,
    height: 16 / 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.8,
    color: AppColors.accentStrong,
  );

  static const button = TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
  );
}
