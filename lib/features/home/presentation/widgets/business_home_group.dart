import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

/// A rounded group of rows separated by hairlines.
class BusinessHomeGroup extends StatelessWidget {
  const BusinessHomeGroup({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: AppColors.card, borderRadius: AppRadius.xl),
    child: Material(
      type: MaterialType.transparency,
      borderRadius: AppRadius.xl,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 56, color: AppColors.border),
            children[i],
          ],
        ],
      ),
    ),
  );
}
