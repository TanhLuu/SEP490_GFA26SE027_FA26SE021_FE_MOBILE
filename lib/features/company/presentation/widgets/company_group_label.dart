import 'package:flutter/material.dart';

import '../../../../app/theme/app_typography.dart';

/// A small label over a group of rows.
class CompanyGroupLabel extends StatelessWidget {
  const CompanyGroupLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 28, bottom: 2),
    child: Text(text.toUpperCase(), style: AppTypography.eyebrow),
  );
}
