import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_radius.dart';

/// Marks a subtree that already sits on a white sheet (a grouped block, a record card), so the
/// rows inside it stay plain and parted by hairlines instead of becoming sheets of their own.
class DOnSheet extends InheritedWidget {
  const DOnSheet({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DOnSheet>() != null;

  @override
  bool updateShouldNotify(DOnSheet oldWidget) => false;
}

/// The ground of one list row. On the page, each row is its own white sheet with a hairline, set
/// apart from the next by a small gap, so every list reads the same way. Inside a sheet
/// ([DOnSheet]) or in dark appearance it stays a plain row over a hairline.
class DRowSurface extends StatelessWidget {
  const DRowSurface({
    super.key,
    required this.child,
    required this.last,
    this.onTap,
    this.vertical = 14,
  });

  final Widget child;
  final bool last;
  final VoidCallback? onTap;
  final double vertical;

  @override
  Widget build(BuildContext context) {
    if (AppColors.isDark || DOnSheet.of(context)) {
      return InkWell(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: last ? null : Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: vertical),
            child: child,
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.xl,
          side: BorderSide(color: AppColors.cardBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: vertical),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Rows that belong together (a settings menu) on one white sheet, parted by inset hairlines.
/// In dark appearance they stay plain rows, as before.
class DSheetGroup extends StatelessWidget {
  const DSheetGroup({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final rows = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
    if (AppColors.isDark) return rows;
    return Material(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.xl,
        side: BorderSide(color: AppColors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: DOnSheet(child: rows),
      ),
    );
  }
}
