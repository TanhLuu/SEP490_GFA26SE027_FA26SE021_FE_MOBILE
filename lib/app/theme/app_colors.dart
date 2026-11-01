import 'package:flutter/painting.dart';
import 'package:flutter/services.dart' show Brightness;

/// Semantic colors shared by the light business interface and its dark appearance.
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
    scaffold: Color(0xFFF8F7F4),
    surface: Color(0xFFFFFFFF),
    subtle: Color(0xFFF2F0EC),
    inputFill: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF1C2530),
    textStrong: Color(0xFF172D45),
    textSecondary: Color(0xFF626D7A),
    textMuted: Color(0xFF626D7A),
    textPlaceholder: Color(0xFF626D7A),
    onPrimary: Color(0xFFFFFFFF),
    border: Color(0xFFE6E1D9),
    borderStrong: Color(0xFFC5BEB3),
    primary: Color(0xFF173B68),
    primaryPressed: Color(0xFF102D50),
    primaryDeep: Color(0xFF173B68),
    primarySubtle: Color(0xFFF0F3F6),
    primaryContainer: Color(0xFFE4EAF0),
    link: Color(0xFF173B68),
    secondary: Color(0xFFF2F0EC),
    secondaryBorder: Color(0xFFE6E1D9),
    secondaryText: Color(0xFF173B68),
    success: Color(0xFF10B981),
    successSurface: Color(0xFFECFDF5),
    successText: Color(0xFF047857),
    warning: Color(0xFFF59E0B),
    warningSurface: Color(0xFFFFFBEB),
    warningBorder: Color(0xFFFDE68A),
    warningText: Color(0xFF8A5200),
    danger: Color(0xFFEF4444),
    dangerAction: Color(0xFFB42318),
    dangerSurface: Color(0xFFFEF2F2),
    inverse: Color(0xFF173B68),
    inverseRaised: Color(0xFF233A59),
    inverseDeep: Color(0xFF0E2347),
    textInverse: Color(0xFFFFFFFF),
    textInverseMuted: Color(0xFFC2D0E0),
    accent: Color(0xFF8A6B3E),
    onAccent: Color(0xFFFFFFFF),
    accentStrong: Color(0xFF6B542F),
    accentOnDark: Color(0xFFDBC59D),
    accentSurface: Color(0xFFF6F1E7),
    shadow: Color(0xFF0E2347),
  );

  static const dark = AppPalette(
    brightness: Brightness.dark,
    scaffold: Color(0xFF11171D),
    surface: Color(0xFF1A222B),
    subtle: Color(0xFF252D35),
    inputFill: Color(0xFF151D25),
    textPrimary: Color(0xFFF3F6FF),
    textStrong: Color(0xFFD4DAEA),
    textSecondary: Color(0xFFA3ACC5),
    textMuted: Color(0xFF8E98B3),
    textPlaceholder: Color(0xFFA3ACC5),
    onPrimary: Color(0xFF0A0E1A),
    border: Color(0xFF303E56),
    borderStrong: Color(0xFF364062),
    primary: Color(0xFFA9C1DA),
    primaryPressed: Color(0xFF9BB3FF),
    primaryDeep: Color(0xFFAFC1FF),
    primarySubtle: Color(0xFF223140),
    primaryContainer: Color(0xFF2D4053),
    link: Color(0xFFB7CDE3),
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
    accent: Color(0xFFDBC59D),
    onAccent: Color(0xFF0A0E1A),
    accentStrong: Color(0xFFDBC59D),
    accentOnDark: Color(0xFFDBC59D),
    accentSurface: Color(0xFF332D23),
    shadow: Color(0xFF000000),
  );
}

/// Semantic color tokens of the palette in use. [AppTheme] switches the palette before the app
/// is rebuilt, so widgets read these while building and never keep them in constants.
abstract final class AppColors {
  /// Matches the web landing page's luxury BrandMark.
  static const landingBrandBlue = Color(0xFF173B68);
  static const landingBrandInk = Color(0xFF172D45);

  /// Membership surfaces use the same quiet palette as other business records.
  static List<Color> get membershipGradient => [surface, surface];
  static Color get membershipInk => textStrong;
  static Color get membershipMuted => textSecondary;
  static Color get membershipFooter => surface;
  static Color get membershipBorder => border;

  /// Assistant content follows the business palette.
  static Color get ai => primary;
  static Color get aiAction => primary;
  static Color get onAi => onPrimary;
  static Color get aiSurface => primarySubtle;
  static Color get aiBorder => border;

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

  /// Business counters and active-tab marks.
  static Color get accent => _palette.accent;
  static Color get onAccent => _palette.onAccent;

  /// Emphasized text on a business accent surface.
  static Color get accentStrong => _palette.accentStrong;
  static Color get accentOnDark => _palette.accentOnDark;
  static Color get accentSurface => _palette.accentSurface;

  /// Navy depth shared by the web workspace and mobile brand surfaces.
  static List<Color> get heroGradient => [_palette.inverse, _palette.inverse];

  /// A restrained shadow for surfaces that need separation from the background.
  static BoxShadow get cardShadow => BoxShadow(
    color: _palette.shadow.withValues(alpha: isDark ? .22 : .04),
    blurRadius: isDark ? 6 : 4,
    offset: const Offset(0, 2),
  );
  static BoxShadow get cardShadowSoft => BoxShadow(
    color: _palette.shadow.withValues(alpha: isDark ? .16 : .035),
    blurRadius: 8,
    offset: const Offset(0, 2),
  );

  /// Floating elements (menus, sheets, floating buttons).
  static BoxShadow get overlayShadow => BoxShadow(
    color: _palette.shadow.withValues(alpha: isDark ? 0.5 : 0.18),
    blurRadius: 28,
    offset: const Offset(0, 12),
  );
}
