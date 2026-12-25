/// 4px spacing grid (docs/DESIGN-SYSTEM.md §6).
abstract final class AppSpacing {
  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s8 = 32;
  static const double s10 = 40;
  static const double s12 = 48;

  /// Horizontal screen padding, the same as the page header's.
  static const double screen = s5;

  /// Minimum interactive touch target (logical px).
  static const double minTouchTarget = 48;

  /// Forms stay readable on tablets / landscape instead of stretching edge to edge.
  static const double maxFormWidth = 480;
}
