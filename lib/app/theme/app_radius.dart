import 'package:flutter/painting.dart';

/// Border radius tokens: generous, soft corners.
abstract final class AppRadius {
  static const xs = BorderRadius.all(Radius.circular(6));
  static const sm = BorderRadius.all(Radius.circular(10));

  /// Icon tiles, small controls.
  static const md = BorderRadius.all(Radius.circular(8));

  /// Buttons, inputs, list rows.
  static const lg = BorderRadius.all(Radius.circular(10));

  /// Cards and panels.
  static const xl = BorderRadius.all(Radius.circular(12));

  /// Hero blocks and the membership card.
  static const xxl = BorderRadius.all(Radius.circular(16));
  static const pill = BorderRadius.all(Radius.circular(9999));
}
