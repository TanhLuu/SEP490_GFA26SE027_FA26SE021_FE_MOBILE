import 'package:flutter/painting.dart';

/// BizConnect primitive palette: deep navy for text and primary actions on a soft cool-white
/// ground, a royal-blue link color and a restrained champagne-gold accent. Widgets use the
/// semantic members of [AppColors], never these.
abstract final class _Palette {
  static const navy950 = Color(0xFF0A1A36);
  static const navy900 = Color(0xFF0E2347);
  static const navy800 = Color(0xFF14306B);
  static const navy700 = Color(0xFF1B3358);
  static const navy600 = Color(0xFF26375A);
  static const slate500 = Color(0xFF5B6B82);
  static const slate400 = Color(0xFF6A7891);
  static const slate300 = Color(0xFF9AA6BA);
  static const mist = Color(0xFFAFC0DB);
  static const ground = Color(0xFFF4F6FA);
  static const tile = Color(0xFFEEF2FA);
  static const chip = Color(0xFFE8EDF7);
  static const well = Color(0xFFE8ECF3);
  static const hairline = Color(0xFFE3E8F0);
  static const line = Color(0xFFD6DDE8);
  static const field = Color(0xFFFAFBFD);
  static const royal = Color(0xFF2F5BEA);
  static const royalSurface = Color(0xFFEEF3FF);
  static const navyContainer = Color(0xFFDCE4F3);
  static const gold500 = Color(0xFFC8A15A);
  static const gold600 = Color(0xFFB08A44);
  static const gold300 = Color(0xFFE5CB94);
  static const gold50 = Color(0xFFFBF4E6);
  static const green600 = Color(0xFF1F9D6B);
  static const green700 = Color(0xFF146C4A);
  static const green50 = Color(0xFFE7F6EF);
  static const amber600 = Color(0xFFC27C0E);
  static const amber700 = Color(0xFF8A5A06);
  static const amber50 = Color(0xFFFDF4E3);
  static const amber200 = Color(0xFFF1D9A8);
  static const red600 = Color(0xFFD14343);
  static const red700 = Color(0xFFB42318);
  static const red50 = Color(0xFFFDECEC);
  static const white = Color(0xFFFFFFFF);
}

/// Semantic color tokens.
abstract final class AppColors {
  static const scaffold = _Palette.ground;
  static const surface = _Palette.white;

  /// Soft navy-tinted fill for icon tiles and quiet surfaces.
  static const subtle = _Palette.tile;
  static const inputFill = _Palette.field;
  static const textPrimary = _Palette.navy900;
  static const textStrong = _Palette.navy600;
  static const textSecondary = _Palette.slate500;
  static const textMuted = _Palette.slate400;
  static const textPlaceholder = _Palette.slate300;
  static const onPrimary = _Palette.white;
  static const border = _Palette.hairline;
  static const borderStrong = _Palette.line;

  /// Primary actions and the brand surface: deep navy.
  static const primary = _Palette.navy900;
  static const primaryPressed = _Palette.navy950;
  static const primaryDeep = _Palette.navy800;
  static const primarySubtle = _Palette.chip;
  static const primaryContainer = _Palette.navyContainer;

  /// Links, focus and inline text actions.
  static const link = _Palette.royal;
  static const focus = _Palette.royal;

  /// Secondary and outline buttons.
  static const secondary = _Palette.well;
  static const secondaryBorder = _Palette.line;
  static const secondaryText = _Palette.navy600;

  static const success = _Palette.green600;
  static const successSurface = _Palette.green50;
  static const successText = _Palette.green700;
  static const warning = _Palette.amber600;
  static const warningSurface = _Palette.amber50;
  static const warningBorder = _Palette.amber200;
  static const warningText = _Palette.amber700;
  static const danger = _Palette.red600;
  static const dangerAction = _Palette.red700;
  static const dangerSurface = _Palette.red50;
  static const info = _Palette.royal;
  static const infoSurface = _Palette.royalSurface;

  /// Dark brand surfaces (hero blocks, membership card).
  static const inverse = _Palette.navy900;
  static const inverseRaised = _Palette.navy700;
  static const inverseDeep = _Palette.navy950;
  static const textInverse = _Palette.white;
  static const textInverseMuted = _Palette.mist;
  static const inverseBorder = Color(0x24FFFFFF);

  /// Champagne gold: eyebrows, membership details, notification dots. Never for actions.
  static const accent = _Palette.gold500;
  static const accentStrong = _Palette.gold600;
  static const accentOnDark = _Palette.gold300;
  static const accentSurface = _Palette.gold50;

  /// Brand gradient of hero blocks and the membership card.
  static const heroGradient = [_Palette.navy800, _Palette.navy900, _Palette.navy950];

  /// Soft two-layer card elevation.
  static const cardShadow = BoxShadow(
    color: Color(0x0A0B1B33),
    blurRadius: 2,
    offset: Offset(0, 1),
  );
  static const cardShadowSoft = BoxShadow(
    color: Color(0x0F0B1B33),
    blurRadius: 28,
    offset: Offset(0, 10),
  );

  /// Floating elements (menus, sheets, floating buttons).
  static const overlayShadow = BoxShadow(
    color: Color(0x380E2347),
    blurRadius: 28,
    offset: Offset(0, 12),
  );
}
