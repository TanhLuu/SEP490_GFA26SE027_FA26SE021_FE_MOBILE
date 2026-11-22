import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

import '../theme/app_typography.dart';
import 'business_shell_helpers.dart';

/// One tab of the bottom bar: ink when active, muted otherwise; the icon cross-fades, no bounce.
class BusinessShellBottomItem extends StatelessWidget {
  const BusinessShellBottomItem({
    super.key,
    required this.tab,
    required this.active,
    required this.onTap,
  });
  final BusinessTab tab;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.primary : AppColors.textMuted;
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      selected: active,
      button: true,
      label: tab.label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        containedInkWell: true,
        highlightShape: BoxShape.rectangle,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSwitcher(
                  duration: Duration(milliseconds: still ? 0 : 180),
                  child: Icon(
                    active ? tab.activeIcon : tab.icon,
                    key: ValueKey(active),
                    size: 25,
                    color: color,
                  ),
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    tab.label,
                    maxLines: 1,
                    style: AppTypography.caption.copyWith(
                      fontSize: 11,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
