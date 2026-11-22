import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';

/// Inserts [gap] between consecutive widgets.
List<Widget> spaced(List<Widget> children, double gap) => [
  for (var i = 0; i < children.length; i++) ...[if (i > 0) SizedBox(height: gap), children[i]],
];

/// An active filter shown under the search field; tapping it removes the filter.
typedef FilterToken = ({String label, VoidCallback onRemove});

/// Bottom sheet holding a list's filters: title with "Đặt lại", the filter controls, "Áp dụng".
/// [builder] gets the sheet's `setState` so controls update while it is open. Returns whether
/// the person applied the filters (false when the sheet was dismissed).
Future<bool> showFilterSheet(
  BuildContext context, {
  required Widget Function(BuildContext context, StateSetter setState) builder,
  VoidCallback? onReset,
  String title = 'Bộ lọc',
}) async {
  final applied = await showModalBottomSheet<bool>(
    useSafeArea: true,
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setState) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.s5,
            0,
            AppSpacing.s5,
            AppSpacing.s5 + MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(title, style: AppTypography.titleLarge.copyWith(fontSize: 22)),
                    ),
                    if (onReset != null)
                      TextButton(onPressed: () => setState(onReset), child: const Text('Đặt lại')),
                  ],
                ),
                const SizedBox(height: AppSpacing.s4),
                builder(sheetContext, setState),
                const SizedBox(height: AppSpacing.s2),
                FilledButton(
                  onPressed: () => Navigator.of(sheetContext).pop(true),
                  child: const Text('Áp dụng'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  return applied ?? false;
}
