import 'package:flutter/painting.dart';

/// Border radius tokens (docs/DESIGN-SYSTEM.md §7).
abstract final class AppRadius {
  static const sm = BorderRadius.all(Radius.circular(6));
  static const md = BorderRadius.all(Radius.circular(8));
  static const lg = BorderRadius.all(Radius.circular(12));
  static const xl = BorderRadius.all(Radius.circular(16));
  static const pill = BorderRadius.all(Radius.circular(9999));
}
