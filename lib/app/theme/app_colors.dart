export 'app_palette.dart';
import 'package:flutter/material.dart' show Colors;
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart' show Brightness;
import 'app_palette.dart';

/// Semantic color tokens of the palette in use. [AppTheme] switches the palette before the app
/// is rebuilt, so widgets read these while building and never keep them in constants.
abstract final class AppColors {
  /// Soft mint membership pass with dark green text.
  static List<Color> get membershipGradient => isDark
      ? const [Color(0xFF1C1C1E), Color(0xFF1C1C1E), Color(0xFF1C1C1E)]
      : const [Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0xFFFFFFFF)];
  static Color get membershipInk => isDark ? const Color(0xFFF5F5F7) : const Color(0xFF0B0D0C);
  static Color get membershipMuted => isDark ? const Color(0xFFAEAEB2) : const Color(0xFF5F6461);
  static Color get membershipFooter => isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF5F5F4);
  static Color get membershipBorder => isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE6E6E4);

  /// Content on an association's own brand color (association header, membership card and pass):
  /// white at fixed strengths, whatever the light/dark appearance.
  static const onBrand = Color(0xFFFFFFFF);
  static const onBrandMuted = Color(0xC7FFFFFF);
  static const onBrandSecondary = Color(0xB3FFFFFF);
  static const onBrandFillStrong = Color(0x4DFFFFFF);
  static const onBrandFill = Color(0x29FFFFFF);
  static const onBrandFillSoft = Color(0x26FFFFFF);
  static const onBrandHairline = Color(0x1FFFFFFF);
  static const onBrandFaint = Color(0x0FFFFFFF);
  static const onBrandWarning = Color(0xFFFCD58A);
  static const onBrandSuccess = Color(0xFF7FE0B8);

  /// Dimmed backdrop around the QR scanner window.
  static const scannerScrim = Color(0xB3000000);
  static AppPalette _palette = AppPalette.light;

  static AppPalette get palette => _palette;
  static bool get isDark => _palette.brightness == Brightness.dark;
  static void use(Brightness brightness) =>
      _palette = brightness == Brightness.dark ? AppPalette.dark : AppPalette.light;

  static Color get scaffold => _palette.scaffold;
  static Color get surface => _palette.surface;

  /// Grouped block: a white card on the grey ground (light), a raised fill on black (dark).
  static Color get card => isDark ? const Color(0xFF1C1C1E) : _palette.surface;

  /// Cards are a lighter ivory on the ivory ground, edged by one warm hairline.
  static Color get cardBorder => isDark ? Colors.transparent : _palette.border;

  /// The membership card: deep emerald, lit from the top right.
  static List<Color> get memberCardGradient => isDark
      ? const [Color(0xFF1D4A3A), Color(0xFF123326), Color(0xFF0C261C)]
      : const [Color(0xFF1E5A45), Color(0xFF0F3B2E), Color(0xFF0B2F24)];

  /// Champagne gold: a fine accent only (card hairline, active dot, quick-action rings).
  static Color get gold => isDark ? const Color(0xFFC9A96E) : const Color(0xFFB08D57);

  /// Gold that reads as text on the ivory ground (4.5:1).
  static Color get goldText => isDark ? const Color(0xFFD9BD86) : const Color(0xFF7E6236);

  /// Gold for text and lines on the emerald card.
  static const goldOnCard = Color(0xFFD9BD86);
  static const goldHairline = Color(0x73C9A96E);
  static const creamOnCard = Color(0xFFF3EBD8);
  static const creamOnCardMuted = Color(0xB8F3EBD8);

  /// Ring of the round quick actions.
  static Color get goldRing => isDark ? const Color(0xFF5A4B30) : const Color(0xFFDCCDAA);

  /// Soft emerald shadow under the membership card.
  static List<BoxShadow> get floatingShadow => isDark
      ? const []
      : [
          BoxShadow(
            color: const Color(0xFF0F3B2E).withValues(alpha: .35),
            blurRadius: 36,
            spreadRadius: -16,
            offset: const Offset(0, 20),
          ),
        ];

  /// Selected item (tab, segment, chosen day): a light green fill with deep green text.
  static Color get pick => _palette.primarySubtle;
  static Color get pickInk => _palette.primaryDeep;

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

  /// The brand green of buttons and links (light mode) for cards that carry white text. It stays the
  /// same green in dark mode, where `primary` turns light to read on dark surfaces.
  static List<Color> get brandCardGradient => [
    AppPalette.light.primary,
    AppPalette.light.primaryDeep,
  ];

  /// Forest green depth for mobile brand surfaces.
  static List<Color> get heroGradient => [
    _palette.inverseDeep,
    _palette.inverse,
    _palette.inverseRaised,
  ];

  /// Cards sit flat on the grouped background: a hairline does the separating, the shadow only
  /// lifts them a touch.
  static BoxShadow get cardShadow => BoxShadow(
    color: _palette.shadow.withValues(alpha: isDark ? 0 : .03),
    blurRadius: 2,
    offset: const Offset(0, 1),
  );
  static BoxShadow get cardShadowSoft => BoxShadow(
    color: _palette.shadow.withValues(alpha: isDark ? 0 : .03),
    blurRadius: 12,
    offset: const Offset(0, 4),
  );

  /// Floating elements (menus, sheets, floating buttons).
  static BoxShadow get overlayShadow => BoxShadow(
    color: _palette.shadow.withValues(alpha: isDark ? 0.5 : 0.18),
    blurRadius: 28,
    offset: const Offset(0, 12),
  );
}
