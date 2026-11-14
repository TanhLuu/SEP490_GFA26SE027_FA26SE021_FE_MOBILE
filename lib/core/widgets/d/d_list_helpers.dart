import '../status_palette.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/app_typography.dart';

/// The bar of a page outside the tab shell (design D): Back and the page's actions on top, the
/// large title under them on the left, shrinking to fit one line.
PreferredSizeWidget dLargeTitleBar(String title, {List<Widget>? actions}) => AppBar(
  actions: actions,
  bottom: PreferredSize(
    preferredSize: const Size.fromHeight(52),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Semantics(
            header: true,
            child: Text(
              title,
              maxLines: 1,
              style: AppTypography.brandTitle.copyWith(
                fontSize: 34,
                height: 40 / 34,
                letterSpacing: -.8,
              ),
            ),
          ),
        ),
      ),
    ),
  ),
);

/// A fact of a detail page: icon, label and value; with [onTap] it opens something.
typedef DFact = ({IconData icon, String label, String value, VoidCallback? onTap});

Color dStatusColor(String status) => statusWordColor(status);
