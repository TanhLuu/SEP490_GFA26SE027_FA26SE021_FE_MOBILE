import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';

/// Section heading between cards: a bold sentence-case title, as on iOS (no decoration).
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.s2, bottom: AppSpacing.s3),
    child: Row(
      children: [
        Expanded(
          child: Semantics(header: true, child: Text(title, style: AppTypography.sectionTitle)),
        ),
        ?trailing,
      ],
    ),
  );
}
