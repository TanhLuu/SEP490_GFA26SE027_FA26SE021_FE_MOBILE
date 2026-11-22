import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';

import '../theme/app_typography.dart';
import 'business_shell_helpers.dart';

class BusinessShellGroupTab extends StatefulWidget {
  const BusinessShellGroupTab({super.key, required this.item, required this.active});
  final BusinessNavItem item;
  final bool active;
  @override
  State<BusinessShellGroupTab> createState() => _GroupTabState();
}

class _GroupTabState extends State<BusinessShellGroupTab> {
  @override
  void initState() {
    super.initState();
    // Keeps the active tab on screen when the row is wider than the phone.
    if (widget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Scrollable.ensureVisible(context, alignment: 0.5);
      });
    }
  }

  @override
  Widget build(BuildContext context) => Semantics(
    selected: widget.active,
    button: true,
    child: InkWell(
      onTap: widget.active ? null : () => context.go(widget.item.path),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: widget.active ? AppColors.primary : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Text(
          widget.item.label,
          style: AppTypography.bodySemiBold.copyWith(
            fontSize: 14,
            fontWeight: widget.active ? FontWeight.w700 : FontWeight.w500,
            color: widget.active ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    ),
  );
}
