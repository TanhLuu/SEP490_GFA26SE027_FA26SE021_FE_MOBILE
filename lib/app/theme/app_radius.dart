import 'package:flutter/painting.dart';

/// Border radius tokens: generous, soft corners.
abstract final class AppRadius {
  static const xs = BorderRadius.all(Radius.circular(6));
  static const sm = BorderRadius.all(Radius.circular(10));

  /// Icon tiles, small controls.
  static const md = BorderRadius.all(Radius.circular(13));

  /// Buttons, inputs, list rows.
  static const lg = BorderRadius.all(Radius.circular(14));

  /// Cards and panels.
  static const xl = BorderRadius.all(Radius.circular(22));

  /// Hero blocks and the membership card.
  static const xxl = BorderRadius.all(Radius.circular(26));
  static const pill = BorderRadius.all(Radius.circular(9999));
}
