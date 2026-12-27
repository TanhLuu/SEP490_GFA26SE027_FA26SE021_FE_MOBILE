import '../status_palette.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/widgets/header_frame.dart';

/// The bar of a page outside the tab shell (design D): Back and the page's actions on top,
/// synchronized to the exact height, padding, and typography of the shell header.
PreferredSizeWidget dLargeTitleBar(String title, {List<Widget>? actions}) => _DLargeTitleBar(
  title: FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Semantics(
      header: true,
      child: Text(title, maxLines: 1, style: AppTypography.screenTitle),
    ),
  ),
  actions: actions,
);

/// The same bar when the title is more than a name: a partner, a progress line, a long file name.
PreferredSizeWidget dWidgetTitleBar(Widget title, {List<Widget>? actions}) =>
    _DLargeTitleBar(title: title, actions: actions);

class _DLargeTitleBar extends StatelessWidget implements PreferredSizeWidget {
  const _DLargeTitleBar({required this.title, this.actions});

  final Widget title;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    return ColoredBox(
      color: AppColors.scaffold,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: SizedBox(
            height: 48,
            child: Padding(
              padding: const EdgeInsets.only(left: 20, right: 16),
              child: Row(
                children: [
                  if (canPop) ...[
                    const HeaderFrame(child: BackButton()),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Align(alignment: Alignment.centerLeft, child: title),
                  ),
                  if (actions != null && actions!.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    IconTheme(
                      data: IconThemeData(color: AppColors.textPrimary, size: 20),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final (i, action) in actions!.indexed) ...[
                            if (i > 0) const SizedBox(width: 6),
                            action is IconButton ? HeaderFrame(child: action) : action,
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A fact of a detail page: icon, label and value; with [onTap] it opens something.
typedef DFact = ({IconData icon, String label, String value, VoidCallback? onTap});

Color dStatusColor(String status) => statusWordColor(status);
