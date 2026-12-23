import 'package:flutter/material.dart';

import '../../../app/theme/app_typography.dart';

/// Building blocks of design D shared by list and detail pages: plain rows over hairlines,
/// a large detail heading, grouped facts on a quiet fill, a date badge and pinned actions.

/// A section heading over a list or a group.
class DHeading extends StatelessWidget {
  const DHeading(this.text, {super.key, this.trailing, this.top = 26});
  final String text;
  final Widget? trailing;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top, bottom: 10),
    child: Row(
      children: [
        Expanded(
          child: Semantics(header: true, child: Text(text, style: AppTypography.sectionTitle)),
        ),
        ?trailing,
      ],
    ),
  );
}
