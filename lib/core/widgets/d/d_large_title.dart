import 'package:flutter/material.dart';

import '../../../app/theme/app_typography.dart';

/// The large title of a page outside the tab shell (34pt, design D).
class DLargeTitle extends StatelessWidget {
  const DLargeTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: AppTypography.brandTitle.copyWith(fontSize: 34, height: 40 / 34, letterSpacing: -.8),
      ),
    ),
  );
}
