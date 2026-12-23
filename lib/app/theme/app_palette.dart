import 'package:flutter/painting.dart';
import 'package:flutter/services.dart' show Brightness;

/// Premium membership look: an ivory ground, deep emerald for actions and the membership card,
/// champagne gold only as a fine accent; Apple-like neutrals in dark appearance.
class AppPalette {
  const AppPalette({
    required this.brightness,
    required this.scaffold,
    required this.surface,
    required this.subtle,
    required this.inputFill,
    required this.textPrimary,
    required this.textStrong,
    required this.textSecondary,
    required this.textMuted,
    required this.textPlaceholder,
    required this.onPrimary,
    required this.border,
    required this.borderStrong,
    required this.primary,
    required this.primaryPressed,
    required this.primaryDeep,
    required this.primarySubtle,
    required this.primaryContainer,
    required this.link,
    required this.secondary,
    required this.secondaryBorder,
    required this.secondaryText,
    required this.success,
    required this.successSurface,
    required this.successText,
    required this.warning,
    required this.warningSurface,
    required this.warningBorder,
    required this.warningText,
    required this.danger,
    required this.dangerAction,
    required this.dangerSurface,
    required this.inverse,
    required this.inverseRaised,
    required this.inverseDeep,
    required this.textInverse,
    required this.textInverseMuted,
    required this.accent,
    required this.onAccent,
    required this.accentStrong,
    required this.accentOnDark,
    required this.accentSurface,
    required this.shadow,
  });

  final Brightness brightness;
  final Color scaffold;
  final Color surface;
  final Color subtle;
  final Color inputFill;
  final Color textPrimary;
  final Color textStrong;
  final Color textSecondary;
  final Color textMuted;
  final Color textPlaceholder;
  final Color onPrimary;
  final Color border;
  final Color borderStrong;
  final Color primary;
  final Color primaryPressed;
  final Color primaryDeep;
  final Color primarySubtle;
  final Color primaryContainer;
  final Color link;
  final Color secondary;
  final Color secondaryBorder;
  final Color secondaryText;
  final Color success;
  final Color successSurface;
  final Color successText;
  final Color warning;
  final Color warningSurface;
  final Color warningBorder;
  final Color warningText;
  final Color danger;
  final Color dangerAction;
  final Color dangerSurface;
  final Color inverse;
  final Color inverseRaised;
  final Color inverseDeep;
  final Color textInverse;
  final Color textInverseMuted;
  final Color accent;
  final Color onAccent;
  final Color accentStrong;
  final Color accentOnDark;
  final Color accentSurface;

  /// Base color of card and overlay shadows.
  final Color shadow;

  static const light = AppPalette(
    brightness: Brightness.light,
    scaffold: Color(0xFFF6F3EC),
    surface: Color(0xFFFCFAF5),
    subtle: Color(0xFFEFEADF),
    inputFill: Color(0xFFFCFAF5),
    textPrimary: Color(0xFF1B1F1C),
    textStrong: Color(0xFF2A2E2A),
    textSecondary: Color(0xFF615F57),
    textMuted: Color(0xFF6B6960),
    textPlaceholder: Color(0xFF727067),
    onPrimary: Color(0xFFFBF7EE),
    border: Color(0xFFE7E1D3),
    borderStrong: Color(0xFFD2C8B3),
    primary: Color(0xFF0F3B2E),
    primaryPressed: Color(0xFF0B2F24),
    primaryDeep: Color(0xFF0F3B2E),
    primarySubtle: Color(0xFFE4EDE6),
    primaryContainer: Color(0xFFCCDDD2),
    link: Color(0xFF0F5A43),
    secondary: Color(0xFFEFEADF),
    secondaryBorder: Color(0xFFE0D8C6),
    secondaryText: Color(0xFF1B1F1C),
    success: Color(0xFF2F7A56),
    successSurface: Color(0xFFE3F3EA),
    successText: Color(0xFF1F6646),
    warning: Color(0xFFB45309),
    warningSurface: Color(0xFFFBEBD5),
    warningBorder: Color(0xFFEBCB9A),
    warningText: Color(0xFF8A4A06),
    danger: Color(0xFFD33A3A),
    dangerAction: Color(0xFFB42318),
    dangerSurface: Color(0xFFFDECEC),
    inverse: Color(0xFF0F3B2E),
    inverseRaised: Color(0xFF1E5A45),
    inverseDeep: Color(0xFF0B2F24),
    textInverse: Color(0xFFF3EBD8),
    textInverseMuted: Color(0xFFD3C8AC),
    accent: Color(0xFF0F5A43),
    onAccent: Color(0xFFFBF7EE),
    accentStrong: Color(0xFF0F5A43),
    accentOnDark: Color(0xFF7FE0B8),
    accentSurface: Color(0xFFE9F0EA),
    shadow: Color(0xFF000000),
  );

  static const dark = AppPalette(
    brightness: Brightness.dark,
    scaffold: Color(0xFF000000),
    surface: Color(0xFF1C1C1E),
    subtle: Color(0xFF2C2C2E),
    inputFill: Color(0xFF1C1C1E),
    textPrimary: Color(0xFFF5F5F7),
    textStrong: Color(0xFFE5E5EA),
    textSecondary: Color(0xFFAEAEB2),
    textMuted: Color(0xFF98989D),
    textPlaceholder: Color(0xFF8E8E93),
    onPrimary: Color(0xFF0B0D0C),
    border: Color(0xFF2C2C2E),
    borderStrong: Color(0xFF48484A),
    primary: Color(0xFF4ADE80),
    primaryPressed: Color(0xFF22C55E),
    primaryDeep: Color(0xFF86EFAC),
    primarySubtle: Color(0xFF14301F),
    primaryContainer: Color(0xFF1C4A2E),
    link: Color(0xFF4ADE80),
    secondary: Color(0xFF2C2C2E),
    secondaryBorder: Color(0xFF48484A),
    secondaryText: Color(0xFFF5F5F7),
    success: Color(0xFF5DD6A3),
    successSurface: Color(0xFF10291F),
    successText: Color(0xFF7FE0B8),
    warning: Color(0xFFFFC163),
    warningSurface: Color(0xFF36290F),
    warningBorder: Color(0xFF5A4318),
    warningText: Color(0xFFFFD08A),
    danger: Color(0xFFFF7B7B),
    dangerAction: Color(0xFFFF8A80),
    dangerSurface: Color(0xFF3A1618),
    inverse: Color(0xFF0F3D26),
    inverseRaised: Color(0xFF155234),
    inverseDeep: Color(0xFF000000),
    textInverse: Color(0xFFFFFFFF),
    textInverseMuted: Color(0xFFAEAEB2),
    accent: Color(0xFF5DD6A3),
    onAccent: Color(0xFF062A1D),
    accentStrong: Color(0xFF5DD6A3),
    accentOnDark: Color(0xFF7FE0B8),
    accentSurface: Color(0xFF12301F),
    shadow: Color(0xFF000000),
  );
}
