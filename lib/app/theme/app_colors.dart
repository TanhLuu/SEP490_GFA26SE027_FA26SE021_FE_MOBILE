import 'package:flutter/painting.dart';

/// BizConnect primitive palette (docs/DESIGN-SYSTEM.md). Widgets use [AppColors] semantic members.
abstract final class _Palette {
  static const blue50 = Color(0xFFEFF6FF);
  static const blue100 = Color(0xFFDBEAFE);
  static const blue500 = Color(0xFF3B82F6);
  static const blue600 = Color(0xFF2563EB);
  static const blue700 = Color(0xFF1D4ED8);
  static const slate50 = Color(0xFFF8FAFC);
  static const slate100 = Color(0xFFF1F5F9);
  static const slate200 = Color(0xFFE2E8F0);
  static const slate300 = Color(0xFFCBD5E1);
  static const slate400 = Color(0xFF94A3B8);
  static const slate500 = Color(0xFF64748B);
  static const slate600 = Color(0xFF475569);
  static const slate700 = Color(0xFF334155);
  static const slate900 = Color(0xFF0F172A);
  static const green600 = Color(0xFF16A34A);
  static const amber600 = Color(0xFFD97706);
  static const red600 = Color(0xFFDC2626);
  static const sky600 = Color(0xFF0284C7);
  static const white = Color(0xFFFFFFFF);
}

/// Semantic color tokens.
abstract final class AppColors {
  static const scaffold = _Palette.slate50;
  static const surface = _Palette.white;
  static const inputFill = _Palette.slate100;
  static const textPrimary = _Palette.slate900;
  static const textSecondary = _Palette.slate600;
  static const textMuted = _Palette.slate500;
  static const textPlaceholder = _Palette.slate400;
  static const textStrong = _Palette.slate700;
  static const onPrimary = _Palette.white;
  static const border = _Palette.slate200;
  static const borderStrong = _Palette.slate300;
  static const primary = _Palette.blue600;
  static const primaryPressed = _Palette.blue700;
  static const primarySubtle = _Palette.blue50;
  static const primaryContainer = _Palette.blue100;
  static const focus = _Palette.blue500;
  static const success = _Palette.green600;
  static const warning = _Palette.amber600;
  static const danger = _Palette.red600;
  static const info = _Palette.sky600;

  /// Restrained card elevation (DESIGN-SYSTEM §8: 0 1px 3px rgba(0,0,0,0.05)).
  static const cardShadow = BoxShadow(
    color: Color(0x0D000000),
    blurRadius: 3,
    offset: Offset(0, 1),
  );
}
