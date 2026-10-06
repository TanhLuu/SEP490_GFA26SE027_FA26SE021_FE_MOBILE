import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import 'brand_mark.dart';

/// Keyboard-safe, safe-area-aware single-column form screen. The heading sits on the page
/// background and the form in a bordered surface card; content scrolls above the keyboard,
/// tapping outside a field dismisses it, and width is capped on tablets / landscape.
class FormScreen extends StatelessWidget {
  const FormScreen({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.footer,
    this.appBarTitle,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? footer;

  /// When set, an app bar with a back button is shown (secondary auth screens).
  final String? appBarTitle;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBarTitle == null ? null : AppBar(title: Text(appBarTitle!)),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screen,
                vertical: AppSpacing.s6,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppSpacing.maxFormWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (appBarTitle == null) ...[
                      const Align(alignment: Alignment.centerLeft, child: BrandMark()),
                      const SizedBox(height: AppSpacing.s8),
                    ],
                    Semantics(header: true, child: Text(title, style: AppTypography.titleLarge)),
                    if (subtitle != null) ...[
                      const SizedBox(height: AppSpacing.s2),
                      Text(subtitle!, style: AppTypography.bodyMedium),
                    ],
                    const SizedBox(height: AppSpacing.s6),
                    DecoratedBox(
                      decoration: const BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppRadius.lg,
                        border: Border.fromBorderSide(BorderSide(color: AppColors.border)),
                        boxShadow: [AppColors.cardShadow],
                      ),
                      child: Padding(padding: const EdgeInsets.all(AppSpacing.s5), child: child),
                    ),
                    if (footer != null) ...[const SizedBox(height: AppSpacing.s4), footer!],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
