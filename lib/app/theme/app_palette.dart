import 'package:flutter/painting.dart';
import 'package:flutter/services.dart' show Brightness;

/// White sheets on a sage page with one green accent (the administration look of the web);
/// Apple-like neutrals in dark appearance.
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
    scaffold: Color(0xFFE6EFEA),
    surface: Color(0xFFFFFFFF),
    subtle: Color(0xFFF0F5F2),
    inputFill: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF0C0E0F),
    textStrong: Color(0xFF24282A),
    textSecondary: Color(0xFF4A5357),
    textMuted: Color(0xFF566064),
    textPlaceholder: Color(0xFF5C6468),
    onPrimary: Color(0xFFFFFFFF),
    border: Color(0xFFD9E4DE),
    borderStrong: Color(0xFFB9C8C0),
    primary: Color(0xFF0A7952),
    primaryPressed: Color(0xFF07543A),
    primaryDeep: Color(0xFF08634A),
    primarySubtle: Color(0xFFDCF0E6),
    primaryContainer: Color(0xFFC8E5D7),
    link: Color(0xFF0A7952),
    secondary: Color(0xFFF0F5F2),
    secondaryBorder: Color(0xFFD9E4DE),
    secondaryText: Color(0xFF0C0E0F),
    success: Color(0xFF2F7A56),
    successSurface: Color(0xFFE3F3EA),
    successText: Color(0xFF1F6646),
    warning: Color(0xFFB86E00),
    warningSurface: Color(0xFFFFF3DC),
    warningBorder: Color(0xFFF2D49B),
    warningText: Color(0xFF8A5200),
    danger: Color(0xFFD33A3A),
    dangerAction: Color(0xFFB42318),
    dangerSurface: Color(0xFFFDECEC),
    inverse: Color(0xFF0F5132),
    inverseRaised: Color(0xFF15683F),
    inverseDeep: Color(0xFF0A3B24),
    textInverse: Color(0xFFFFFFFF),
    textInverseMuted: Color(0xFFB5DCC3),
    accent: Color(0xFF0A7952),
    onAccent: Color(0xFFFFFFFF),
    accentStrong: Color(0xFF0A7952),
    accentOnDark: Color(0xFF7FE0B8),
    accentSurface: Color(0xFFEAF5EF),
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
