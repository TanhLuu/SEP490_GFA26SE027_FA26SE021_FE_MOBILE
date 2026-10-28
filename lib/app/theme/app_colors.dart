import 'package:flutter/painting.dart';
import 'package:flutter/services.dart' show Brightness;

/// One complete set of BizConnect colors. [light] is a bright cobalt on a cool paper ground with a
/// saffron accent; [dark] keeps the same hues on deep ink, lifted so text and actions stay legible.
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
    scaffold: Color(0xFFF4F6FA),
    surface: Color(0xFFFFFFFF),
    subtle: Color(0xFFEEF2F8),
    inputFill: Color(0xFFFAFBFE),
    textPrimary: Color(0xFF0F1D30),
    textStrong: Color(0xFF263049),
    textSecondary: Color(0xFF3E526A),
    textMuted: Color(0xFF647890),
    textPlaceholder: Color(0xFF8A93AB),
    onPrimary: Color(0xFFFFFFFF),
    border: Color(0xFFE3E8F0),
    borderStrong: Color(0xFFD6DDE8),
    primary: Color(0xFF0E2347),
    primaryPressed: Color(0xFF0A1A36),
    primaryDeep: Color(0xFF163D6D),
    primarySubtle: Color(0xFFE8EDF7),
    primaryContainer: Color(0xFFDCE7F4),
    link: Color(0xFF1A56DB),
    secondary: Color(0xFFE9EEFB),
    secondaryBorder: Color(0xFFC9D2E6),
    secondaryText: Color(0xFF263049),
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
    inverse: Color(0xFF163D6D),
    inverseRaised: Color(0xFF233A59),
    inverseDeep: Color(0xFF0E2347),
    textInverse: Color(0xFFFFFFFF),
    textInverseMuted: Color(0xFFC2D0E0),
    accent: Color(0xFFE4C87F),
    onAccent: Color(0xFF2A1A00),
    accentStrong: Color(0xFF9E7D36),
    accentOnDark: Color(0xFFE4C87F),
    accentSurface: Color(0xFFF7F1E1),
    shadow: Color(0xFF0E2347),
  );

  static const dark = AppPalette(
    brightness: Brightness.dark,
    scaffold: Color(0xFF0A0E1A),
    surface: Color(0xFF161F30),
    subtle: Color(0xFF1B2338),
    inputFill: Color(0xFF10172A),
    textPrimary: Color(0xFFF3F6FF),
    textStrong: Color(0xFFD4DAEA),
    textSecondary: Color(0xFFA3ACC5),
    textMuted: Color(0xFF8E98B3),
    textPlaceholder: Color(0xFF6B7592),
    onPrimary: Color(0xFF0A0E1A),
    border: Color(0xFF303E56),
    borderStrong: Color(0xFF364062),
    primary: Color(0xFF7D9CFF),
    primaryPressed: Color(0xFF9BB3FF),
    primaryDeep: Color(0xFFAFC1FF),
    primarySubtle: Color(0xFF1C2850),
    primaryContainer: Color(0xFF22305E),
    link: Color(0xFF93AEFF),
    secondary: Color(0xFF1B2338),
    secondaryBorder: Color(0xFF364062),
    secondaryText: Color(0xFFD4DAEA),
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
    inverse: Color(0xFF163D6D),
    inverseRaised: Color(0xFF284C72),
    inverseDeep: Color(0xFF102744),
    textInverse: Color(0xFFFFFFFF),
    textInverseMuted: Color(0xFFC7D2FF),
    accent: Color(0xFFFFC163),
    onAccent: Color(0xFF2A1A00),
    accentStrong: Color(0xFFFFD08A),
    accentOnDark: Color(0xFFFFC163),
    accentSurface: Color(0xFF36290F),
    shadow: Color(0xFF000000),
  );
}

/// Semantic color tokens of the palette in use. [AppTheme] switches the palette before the app
/// is rebuilt, so widgets read these while building and never keep them in constants.
abstract final class AppColors {
  /// Matches the web landing page's luxury BrandMark.
  static const landingBrandBlue = Color(0xFF1A56DB);
  static const landingBrandInk = Color(0xFF0F1D30);

  /// Warm membership card, distinct from navy greeting banners in both appearances.
  static List<Color> get membershipGradient => isDark
      ? const [Color(0xFF332D21), Color(0xFF453A25), Color(0xFF30291F)]
      : const [Color(0xFFFFF6DF), Color(0xFFF3E3B9), Color(0xFFE9CF91)];
  static Color get membershipInk => isDark ? const Color(0xFFF5E7C4) : const Color(0xFF26364A);
  static Color get membershipMuted => isDark ? const Color(0xFFC9B990) : const Color(0xFF6D614A);
  static Color get membershipFooter => isDark ? const Color(0xFF382F20) : const Color(0xFFF3E4BF);
  static Color get membershipBorder => isDark ? const Color(0xFF6E5A32) : const Color(0xFFDBC58D);

  /// BizConnect Web business logo gradient, converted from its OKLCH brand tokens.
  static const logoGradient = [Color(0xFF00ADCE), Color(0xFF466BF4), Color(0xFF8264E7)];
  static const authLogoFill = Color(0xFF22538F);
  static const authLogoBorder = Color(0xFF2E68B0);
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

  /// Primary actions and the brand surface: cobalt.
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

  /// Saffron: counters, the active-tab mark, event dates. Text on it uses [onAccent].
  static Color get accent => _palette.accent;
  static Color get onAccent => _palette.onAccent;

  /// Saffron dark enough for text on light surfaces.
  static Color get accentStrong => _palette.accentStrong;
  static Color get accentOnDark => _palette.accentOnDark;
  static Color get accentSurface => _palette.accentSurface;

  /// Navy depth shared by the web workspace and mobile brand surfaces.
  static List<Color> get heroGradient => [
    _palette.inverseDeep,
    _palette.inverse,
    _palette.inverseRaised,
  ];

  /// Light mode uses a blue ambient shadow; dark mode uses compact neutral depth.
  static BoxShadow get cardShadow => BoxShadow(
    color: _palette.shadow.withValues(alpha: isDark ? .22 : .04),
    blurRadius: isDark ? 6 : 4,
    offset: const Offset(0, 2),
  );
  static BoxShadow get cardShadowSoft => BoxShadow(
    color: isDark
        ? _palette.shadow.withValues(alpha: .24)
        : const Color(0xFF60A5FA).withValues(alpha: .19),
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
