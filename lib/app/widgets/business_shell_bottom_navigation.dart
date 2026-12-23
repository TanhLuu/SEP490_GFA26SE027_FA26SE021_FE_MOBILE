import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import '../../core/widgets/unsaved_changes.dart';
import '../theme/app_colors.dart';

import 'business_shell_helpers.dart';
import 'business_shell_bottom_item.dart';

/// Bottom bar with the four tabs. Account-menu pages select no tab.
class BusinessShellBottomNavigation extends StatelessWidget {
  const BusinessShellBottomNavigation({super.key, required this.selected});

  /// The header group in view (-1 for account-menu pages).
  final int selected;

  @override
  Widget build(BuildContext context) {
    final active = businessShellTabOf(selected);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height:
              62 + (MediaQuery.textScalerOf(context).scale(12) - 12).clamp(0, double.infinity) * 3,
          child: Row(
            children: [
              for (var i = 0; i < businessTabs.length; i++)
                Expanded(
                  child: BusinessShellBottomItem(
                    tab: businessTabs[i],
                    active: i == active,
                    onTap: () async {
                      if (!await UnsavedChanges.mayLeave() || !context.mounted) return;
                      context.go(businessNavigation[businessTabs[i].groups.first].items.first.path);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
