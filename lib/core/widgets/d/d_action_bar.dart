import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';

/// Actions pinned under a page: the main one filled, an optional second one beside it.
class DActionBar extends StatelessWidget {
  const DActionBar({super.key, required this.primary, this.secondary});
  final Widget primary;
  final Widget? secondary;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.scaffold,
      border: Border(top: BorderSide(color: AppColors.border)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
        child: Row(
          children: [
            if (secondary != null) ...[secondary!, const SizedBox(width: 10)],
            Expanded(child: primary),
          ],
        ),
      ),
    ),
  );
}
