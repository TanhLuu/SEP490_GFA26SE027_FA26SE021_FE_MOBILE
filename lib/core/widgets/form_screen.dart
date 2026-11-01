import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import 'brand_mark.dart';

/// A single-column form with room for the keyboard and scaled text.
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
  final String? appBarTitle;

  @override
  Widget build(BuildContext context) {
    final canPop = appBarTitle != null || Navigator.of(context).canPop();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppColors.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SafeArea(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => FocusScope.of(context).unfocus(),
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(AppSpacing.screen),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: AppSpacing.maxFormWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          if (canPop) const BackButton(),
                          if (canPop && appBarTitle != null) const SizedBox(width: AppSpacing.s2),
                          if (appBarTitle != null)
                            Expanded(child: Text(appBarTitle!, style: AppTypography.titleSmall))
                          else
                            const Expanded(child: BrandMark()),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s6),
                      Padding(
                        padding: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(title, style: AppTypography.brandTitle),
                              ),
                              if (subtitle != null) ...[
                                const SizedBox(height: AppSpacing.s2),
                                Text(subtitle!, style: AppTypography.bodyMedium),
                              ],
                              const SizedBox(height: AppSpacing.s6),
                              child,
                            ],
                          ),
                        ),
                      ),
                      if (footer != null) ...[const SizedBox(height: AppSpacing.s4), footer!],
                      const SizedBox(height: AppSpacing.s6),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
