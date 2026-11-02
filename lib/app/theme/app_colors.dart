import 'package:flutter/painting.dart';
import 'package:flutter/services.dart' show Brightness;

/// Forest green and white brand colors, with a matching green palette for dark appearance.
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
    scaffold: Color(0xFFF7F9F7),
    surface: Color(0xFFFFFFFF),
    subtle: Color(0xFFEDF4EF),
    inputFill: Color(0xFFFCFDFC),
    textPrimary: Color(0xFF182B23),
    textStrong: Color(0xFF243E32),
    textSecondary: Color(0xFF486052),
    textMuted: Color(0xFF667C6E),
    textPlaceholder: Color(0xFF7C8D82),
    onPrimary: Color(0xFFFFFFFF),
    border: Color(0xFFDEE8E1),
    borderStrong: Color(0xFFBECFC3),
    primary: Color(0xFF173D32),
    primaryPressed: Color(0xFF123126),
    primaryDeep: Color(0xFF1F4D40),
    primarySubtle: Color(0xFFE9F2EC),
    primaryContainer: Color(0xFFD8E9DF),
    link: Color(0xFF1F4D40),
    secondary: Color(0xFFEDF4EF),
    secondaryBorder: Color(0xFFBDD2C4),
    secondaryText: Color(0xFF243E32),
    success: Color(0xFF0E7A4E),
    successSurface: Color(0xFFDCF4E7),
    successText: Color(0xFF0B6340),
    warning: Color(0xFFB86E00),
    warningSurface: Color(0xFFFFF0D3),
    warningBorder: Color(0xFFF5D49A),
    warningText: Color(0xFF8A5200),
    danger: Color(0xFFD33A3A),
    dangerAction: Color(0xFFB42318),
    dangerSurface: Color(0xFFFDECEC),
    inverse: Color(0xFF1F4D40),
    inverseRaised: Color(0xFF2B5C49),
    inverseDeep: Color(0xFF173D32),
    textInverse: Color(0xFFFFFFFF),
    textInverseMuted: Color(0xFFD0E2D6),
    accent: Color(0xFFB7D7C2),
    onAccent: Color(0xFF183D2D),
    accentStrong: Color(0xFF2C624A),
    accentOnDark: Color(0xFFB7D7C2),
    accentSurface: Color(0xFFF0F6F1),
    shadow: Color(0xFF173D32),
  );

  static const dark = AppPalette(
    brightness: Brightness.dark,
    scaffold: Color(0xFF0C1712),
    surface: Color(0xFF15261D),
    subtle: Color(0xFF1B3025),
    inputFill: Color(0xFF102018),
    textPrimary: Color(0xFFF2F7F3),
    textStrong: Color(0xFFD8E5DC),
    textSecondary: Color(0xFFB0C6B7),
    textMuted: Color(0xFF96B09F),
    textPlaceholder: Color(0xFF789183),
    onPrimary: Color(0xFF0C1712),
    border: Color(0xFF2D4838),
    borderStrong: Color(0xFF3B5847),
    primary: Color(0xFF9CCFAF),
    primaryPressed: Color(0xFFB5DDC4),
    primaryDeep: Color(0xFFC0E2CD),
    primarySubtle: Color(0xFF193C2B),
    primaryContainer: Color(0xFF234C37),
    link: Color(0xFFADD8BD),
    secondary: Color(0xFF1B3025),
    secondaryBorder: Color(0xFF3B5847),
    secondaryText: Color(0xFFD8E5DC),
    success: Color(0xFF5ED39C),
    successSurface: Color(0xFF123022),
    successText: Color(0xFF7FE0B2),
    warning: Color(0xFFFFC163),
    warningSurface: Color(0xFF36290F),
    warningBorder: Color(0xFF5A4318),
    warningText: Color(0xFFFFD08A),
    danger: Color(0xFFFF7B7B),
    dangerAction: Color(0xFFFF8A80),
    dangerSurface: Color(0xFF3A1618),
    inverse: Color(0xFF1F4D40),
    inverseRaised: Color(0xFF2B5C49),
    inverseDeep: Color(0xFF173D32),
    textInverse: Color(0xFFFFFFFF),
    textInverseMuted: Color(0xFFD0E2D6),
    accent: Color(0xFFB7D7C2),
    onAccent: Color(0xFF183D2D),
    accentStrong: Color(0xFFB5DDC4),
    accentOnDark: Color(0xFFB7D7C2),
    accentSurface: Color(0xFF193C2B),
    shadow: Color(0xFF000000),
  );
}

/// Semantic color tokens of the palette in use. [AppTheme] switches the palette before the app
/// is rebuilt, so widgets read these while building and never keep them in constants.
abstract final class AppColors {
  /// Forest green wordmark accent shared by the mobile entry screens.
  static const landingBrand = Color(0xFF1F4D40);
  static const landingBrandInk = Color(0xFF182B23);

  /// Soft mint membership pass with dark green text.
  static List<Color> get membershipGradient => isDark
      ? const [Color(0xFF193C2B), Color(0xFF234C37), Color(0xFF193C2B)]
      : const [Color(0xFFEFF8F1), Color(0xFFDDEFE2), Color(0xFFCBE5D4)];
  static Color get membershipInk => isDark ? const Color(0xFFE2F1E7) : const Color(0xFF1F4D40);
  static Color get membershipMuted => isDark ? const Color(0xFFB0C6B7) : const Color(0xFF486052);
  static Color get membershipFooter => isDark ? const Color(0xFF1B3025) : const Color(0xFFDFEFE4);
  static Color get membershipBorder => isDark ? const Color(0xFF3B5847) : const Color(0xFFB6D5C1);

  /// Forest green logo gradient.
  static const logoGradient = [Color(0xFF397D62), Color(0xFF285D48), Color(0xFF1F4D40)];
  static const authLogoFill = Color(0xFF285D48);
  static const authLogoBorder = Color(0xFF397D62);
  static AppPalette _palette = AppPalette.light;

  static AppPalette get palette => _palette;
  static bool get isDark => _palette.brightness == Brightness.dark;
  static void use(Brightness brightness) =>
      _palette = brightness == Brightness.dark ? AppPalette.dark : AppPalette.light;

  static Color get scaffold => _palette.scaffold;
  static Color get surface => _palette.surface;

  /// Quiet tinted fill for icon tiles, segmented tracks and secondary surfaces.
  static Color get subtle => _palette.subtle;
  static Color get inputFill => _palette.inputFill;
  static Color get textPrimary => _palette.textPrimary;
  static Color get textStrong => _palette.textStrong;
  static Color get textSecondary => _palette.textSecondary;
  static Color get textMuted => _palette.textMuted;
  static Color get textPlaceholder => _palette.textPlaceholder;
  static Color get onPrimary => _palette.onPrimary;
  static Color get border => _palette.border;
  static Color get borderStrong => _palette.borderStrong;

  /// Primary forest green actions and brand surfaces.
  static Color get primary => _palette.primary;
  static Color get primaryPressed => _palette.primaryPressed;
  static Color get primaryDeep => _palette.primaryDeep;
  static Color get primarySubtle => _palette.primarySubtle;
  static Color get primaryContainer => _palette.primaryContainer;

  /// Links, focus and inline text actions.
  static Color get link => _palette.link;

  /// Secondary and outline buttons.
  static Color get secondary => _palette.secondary;
  static Color get secondaryBorder => _palette.secondaryBorder;
  static Color get secondaryText => _palette.secondaryText;

  static Color get success => _palette.success;
  static Color get successSurface => _palette.successSurface;
  static Color get successText => _palette.successText;
  static Color get warning => _palette.warning;
  static Color get warningSurface => _palette.warningSurface;
  static Color get warningBorder => _palette.warningBorder;
  static Color get warningText => _palette.warningText;
  static Color get danger => _palette.danger;
  static Color get dangerAction => _palette.dangerAction;
  static Color get dangerSurface => _palette.dangerSurface;
  static Color get info => _palette.link;
  static Color get infoSurface => _palette.primarySubtle;

  /// Brand surfaces with light text (membership pass, hero blocks).
  static Color get inverse => _palette.inverse;
  static Color get inverseRaised => _palette.inverseRaised;
  static Color get inverseDeep => _palette.inverseDeep;
  static Color get textInverse => _palette.textInverse;
  static Color get textInverseMuted => _palette.textInverseMuted;
  static Color get inverseBorder => const Color(0x33FFFFFF);

  /// Soft green accents for counters, active tabs and event dates.
  static Color get accent => _palette.accent;
  static Color get onAccent => _palette.onAccent;

  /// Green accent text on light surfaces.
  static Color get accentStrong => _palette.accentStrong;
  static Color get accentOnDark => _palette.accentOnDark;
  static Color get accentSurface => _palette.accentSurface;

  /// Forest green depth for mobile brand surfaces.
  static List<Color> get heroGradient => [
    _palette.inverseDeep,
    _palette.inverse,
    _palette.inverseRaised,
  ];

  /// Light mode uses a soft green shadow; dark mode uses compact neutral depth.
  static BoxShadow get cardShadow => BoxShadow(
    color: _palette.shadow.withValues(alpha: isDark ? .22 : .04),
    blurRadius: isDark ? 6 : 4,
    offset: const Offset(0, 2),
  );
  static BoxShadow get cardShadowSoft => BoxShadow(
    color: isDark
        ? _palette.shadow.withValues(alpha: .24)
        : const Color(0xFF78A88B).withValues(alpha: .19),
    blurRadius: isDark ? 12 : 26,
    spreadRadius: isDark ? -3 : 1,
    offset: Offset(0, isDark ? 4 : 10),
  );

  /// Floating elements (menus, sheets, floating buttons).
  static BoxShadow get overlayShadow => BoxShadow(
    color: _palette.shadow.withValues(alpha: isDark ? 0.5 : 0.18),
    blurRadius: 28,
    offset: const Offset(0, 12),
  );
}
