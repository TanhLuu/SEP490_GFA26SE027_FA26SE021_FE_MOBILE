import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

import '../../app/theme/app_spacing.dart';

/// A large answer row (design D): light fill, rounded, an ink outline when chosen. Wraps a radio
/// or checkbox tile without changing how it works.
class ChoiceFrame extends StatelessWidget {
  const ChoiceFrame({super.key, required this.selected, required this.child});
  final bool selected;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.s2),
    child: AnimatedContainer(
      duration: Duration(milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 160),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        border: Border.all(color: selected ? AppColors.primary : Colors.transparent, width: 1.5),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        child: Material(type: MaterialType.transparency, child: child),
      ),
    ),
  );
}
