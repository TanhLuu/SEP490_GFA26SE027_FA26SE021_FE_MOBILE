import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';

/// Keyboard-safe, safe-area-aware single-column form screen. Content scrolls above the keyboard,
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
                      const BrandMark(),
                      const SizedBox(height: AppSpacing.s6),
                    ],
                    Semantics(header: true, child: Text(title, style: AppTypography.titleLarge)),
                    if (subtitle != null) ...[
                      const SizedBox(height: AppSpacing.s2),
                      Text(subtitle!, style: AppTypography.bodyMedium),
                    ],
                    const SizedBox(height: AppSpacing.s6),
                    child,
                    if (footer != null) ...[
                      const SizedBox(height: AppSpacing.s6),
                      const Divider(),
                      const SizedBox(height: AppSpacing.s2),
                      footer!,
                    ],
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

class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'BizConnect',
      excludeSemantics: true,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.primary, borderRadius: AppRadius.md),
            child: Text('BC', style: AppTypography.button.copyWith(color: AppColors.onPrimary)),
          ),
          const SizedBox(width: AppSpacing.s2),
          const Text('BizConnect', style: AppTypography.titleSmall),
        ],
      ),
    );
  }
}
